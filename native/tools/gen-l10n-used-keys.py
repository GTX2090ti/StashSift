#!/usr/bin/env python3
"""生成单测用的 L10n key 清单，并提供 --check 护栏。

用法（在 native/ 下）：
    python tools/gen-l10n-used-keys.py           # 重新生成 entry/src/test/L10nUsedKeys.ets
    python tools/gen-l10n-used-keys.py --check   # 只校验生成物是否最新（不写仓库文件）

扫描两部分：
1. src/main 下所有 L10n.translate(...) 的静态字符串字面量：
   - 单引号 / 双引号均可，允许调用内空白与跨行调用；
   - 反引号模板字符串：不含 ${...} 的静态模板按字面量扫描；含插值的动态模板
     无法静态解析，会打印一条 WARN 到 stderr 并跳过（不静默漏掉）。
2. src/main 下所有 .ets 文件里的动态 key 常量（不限 common/L10nKeys.ets）：
   - 约定：只有名字以 L10N_KEY_ 开头的 export const 字符串才视为文案常量；
     颜色 / 存储键 / 其他业务字符串常量（如 HMS_BRAND、CLEAR_VALUE）不是文案 key，
     不计入 used-keys，避免污染 EN / JA 一致性断言；
   - export const NAME[: string] = '...' 或 "..."；
   - 名字允许小写开头，`: string` 可省略，行尾分号可省略。

输出：entry/src/test/L10nUsedKeys.ets：
- L10N_USED_KEYS：按出现顺序去重的全部 key；
- L10N_KEY_CONSTANTS：由 src/main 下所有 L10N_KEY_* const 声明自动收集的常量值
  （不再由源码手工维护数组，值去重）。
L10n.test.ets 用它们与 EN / JA 表比对：漏一条就失败。

--check 会把生成结果先写到临时文件，再与已提交的 L10nUsedKeys.ets 逐字比对；
不一致时打印 unified diff 并以非 0 退出（不会就地重写，避免掩盖「改文案忘了重新生成」）。
"""
import difflib
import os
import re
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MAIN = os.path.join(ROOT, 'entry', 'src', 'main')
OUT = os.path.join(ROOT, 'entry', 'src', 'test', 'L10nUsedKeys.ets')
# 约定：只有以该前缀命名的 export const 字符串才是 L10n 文案常量。
L10N_KEY_PREFIX = 'L10N_KEY_'

# 调用名允许点号两侧有空白；参数允许任意空白（\s 含换行）；参数为单引号、双引号或反引号字面量
TRANSLATE_PATTERN = re.compile(
    r"L10n\s*\.\s*translate\s*\(\s*"
    r"(?:"
    r"'((?:[^'\\]|\\.)*)'"
    r'|"((?:[^"\\]|\\.)*)"'
    r"|`((?:[^`\\]|\\.)*)`"
    r")"
    r"\s*\)",
    re.S,
)

# export const 常量：名字首字符不限大小写，`: string` 可选，分号可选，行尾注释可选
CONST_PATTERN = re.compile(
    r"^[ \t]*export\s+const\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*(?::\s*string\s*)?=\s*"
    r"(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")"
    r"\s*;?[ \t]*(?://[^\n]*)?$",
    re.M,
)

_ESCAPES = {
    'n': '\n',
    't': '\t',
    'r': '\r',
    '\\': '\\',
    "'": "'",
    '"': '"',
    '`': '`',
    '$': '$',
}


def _unescape(raw):
    out = []
    i = 0
    while i < len(raw):
        c = raw[i]
        if c == '\\' and i + 1 < len(raw):
            nxt = raw[i + 1]
            out.append(_ESCAPES.get(nxt, nxt))
            i += 2
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def _has_template_substitution(raw):
    """反引号内容里是否有未转义的 ${...} 插值。"""
    i = 0
    while i < len(raw):
        c = raw[i]
        if c == '\\' and i + 1 < len(raw):
            i += 2
            continue
        if c == '$' and i + 1 < len(raw) and raw[i + 1] == '{':
            return True
        i += 1
    return False


def _add_key(seen, seen_set, key):
    if key not in seen_set:
        seen_set.add(key)
        seen.append(key)


def scan_text(text, rel_path='<text>'):
    """扫描一段 ArkTS 源码里的 L10n.translate(...) 调用，返回 (keys, warnings)。"""
    keys = []
    warnings = []
    for m in TRANSLATE_PATTERN.finditer(text):
        if m.group(1) is not None:
            raw = m.group(1)
        elif m.group(2) is not None:
            raw = m.group(2)
        else:
            raw = m.group(3)
            if _has_template_substitution(raw):
                line = text.count('\n', 0, m.start()) + 1
                snippet = m.group(0).replace('\n', ' ')
                if len(snippet) > 80:
                    snippet = snippet[:77] + '...'
                warnings.append(
                    'WARN: skipped non-static L10n.translate template at %s:%d (%s); '
                    'use a static string literal so it can be checked'
                    % (rel_path, line, snippet)
                )
                continue
        keys.append(_unescape(raw))
    return keys, warnings


def scan_const_text(text):
    """扫描 export const 字符串声明，返回文案常量 [(name, value), ...]。

    判定约定：只收集名字以 L10N_KEY_ 开头的声明（不限文件）；其余 export const
    字符串（颜色、缓存键、业务配置等）不是界面文案，不计入 used-keys。
    """
    consts = []
    for m in CONST_PATTERN.finditer(text):
        name = m.group(1)
        if not name.startswith(L10N_KEY_PREFIX):
            continue
        raw = m.group(2) if m.group(2) is not None else m.group(3)
        consts.append((name, _unescape(raw)))
    return consts


def collect_all():
    """返回 (used_keys, const_values, warnings)。"""
    seen = []
    seen_set = set()
    warnings = []
    const_values = []
    const_seen = set()
    # 目录与文件都排序，保证不同机器 / 文件系统上的输出顺序稳定（--check 可比对）
    for dirpath, dirnames, filenames in os.walk(MAIN):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith('.ets'):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, ROOT).replace('\\', '/')
            with open(path, encoding='utf-8') as f:
                text = f.read()
            keys, warns = scan_text(text, rel)
            for key in keys:
                _add_key(seen, seen_set, key)
            warnings.extend(warns)
            # 动态 key 常量：扫描 src/main 下所有文件的 export const（按名字前缀过滤）
            for _name, value in scan_const_text(text):
                if value not in const_seen:
                    const_seen.add(value)
                    const_values.append(value)
    # 常量值也进入 used-keys（与 translate 字面量去重）
    for value in const_values:
        _add_key(seen, seen_set, value)
    return seen, const_values, warnings


def collect():
    keys, _const_values, warnings = collect_all()
    _emit_warnings(warnings)
    return keys


def _emit_warnings(warnings):
    for w in warnings:
        print(w, file=sys.stderr)


def _print_skip_summary(warnings):
    """在 stdout 打出「跳过」汇总（跳过≠失败，退出码仍为 0，但必须可见）。"""
    n = len(warnings)
    if n > 0:
        print('WARN: skipped %d non-static templates during L10n scan '
              '(dynamic templates cannot be statically checked; details on stderr)' % n)
    else:
        print('L10n scan: skipped 0 non-static templates')


def _quote(key):
    return "'" + key.replace("'", "\\'") + "'"


def render(keys, const_keys):
    lines = [
        '/**',
        ' * 自动生成，请勿手改：python tools/gen-l10n-used-keys.py',
        ' *',
        ' * L10N_USED_KEYS：src/main 下所有 L10n.translate(...) 的静态字面量 key 与',
        ' * src/main 下所有 L10N_KEY_* 文案常量（按出现顺序去重）。',
        ' * L10N_KEY_CONSTANTS：由 src/main 下所有 L10N_KEY_* export const 声明自动收集。',
        ' * L10n.test.ets 用它们校验 EN / JA 表覆盖完整；',
        ' * 真正的「忘跑生成器」护栏是 python tools/gen-l10n-used-keys.py --check。',
        ' */',
        'export const L10N_USED_KEYS: string[] = [',
    ]
    for k in keys:
        lines.append('  ' + _quote(k) + ',')
    lines.append('];')
    lines.append('')
    lines.append('/** src/main 下 L10N_KEY_* 的 export const 声明值（自动收集，请勿手改） */')
    lines.append('export const L10N_KEY_CONSTANTS: string[] = [')
    for k in const_keys:
        lines.append('  ' + _quote(k) + ',')
    lines.append('];')
    return '\n'.join(lines) + '\n'


def check():
    keys, const_keys, warnings = collect_all()
    _emit_warnings(warnings)
    _print_skip_summary(warnings)
    expected = render(keys, const_keys)
    existing = ''
    if os.path.exists(OUT):
        with open(OUT, encoding='utf-8') as f:
            existing = f.read()
    # 生成结果写到临时文件，再与已提交的生成物比对；不修改仓库文件
    tmp_dir = tempfile.mkdtemp(prefix='l10n-keys-check-')
    tmp_path = os.path.join(tmp_dir, 'L10nUsedKeys.ets')
    try:
        with open(tmp_path, 'w', encoding='utf-8', newline='\n') as f:
            f.write(expected)
        with open(tmp_path, encoding='utf-8') as f:
            generated = f.read()
        if existing == generated:
            print('OK: L10nUsedKeys.ets is up to date (%d keys, %d constants)' %
                  (len(keys), len(const_keys)))
            return 0
        rel = os.path.relpath(OUT, ROOT).replace('\\', '/')
        diff = difflib.unified_diff(
            existing.splitlines(keepends=True),
            generated.splitlines(keepends=True),
            fromfile=rel + ' (committed)',
            tofile=rel + ' (generated)',
        )
        sys.stdout.writelines(diff)
        print('')
        print('ERROR: %s is out of date. Run: python tools/gen-l10n-used-keys.py' % rel)
        return 1
    finally:
        try:
            os.remove(tmp_path)
        except OSError:
            pass
        try:
            os.rmdir(tmp_dir)
        except OSError:
            pass


def main(argv=None):
    # Windows 默认控制台编码（gbk）打印 diff 时遇到 › 等字符会抛 UnicodeEncodeError，
    # 统一按 UTF-8 输出，保证失败时能完整打印 diff 而非因编码崩溃。
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding='utf-8', errors='replace')
        except Exception:
            pass
    args = sys.argv[1:] if argv is None else argv
    if '--help' in args or '-h' in args:
        print(__doc__)
        return 0
    if '--check' in args:
        return check()
    keys, const_keys, warnings = collect_all()
    _emit_warnings(warnings)
    _print_skip_summary(warnings)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(render(keys, const_keys))
    print('wrote %d keys (%d constants) to %s' % (len(keys), len(const_keys), OUT))
    return 0


if __name__ == '__main__':
    sys.exit(main())
