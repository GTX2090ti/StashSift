#!/usr/bin/env python3
"""生成单测用的 L10n key 清单，并提供 --check 护栏。

用法（在 native/ 下）：
    python tools/gen-l10n-used-keys.py           # 重新生成 entry/src/test/L10nUsedKeys.ets
    python tools/gen-l10n-used-keys.py --check   # 只校验生成物是否最新（不写仓库文件）

扫描两部分：
1. src/main 下所有 L10n.translate(...) 的静态字符串字面量：
   - 扫描前用状态机剥离 `//` / `/* ... */` 注释，并把字符串字面量内容掩掉，
     因此注释里的 `L10n.translate` 与字符串字面量里包含的 `L10n.translate` 文本
     都不会被当成 key（真实代码里的 translate 调用不受影响）；
   - 单引号 / 双引号均可，允许调用内空白与跨行调用；
   - 反引号模板字符串：不含 ${...} 的静态模板按字面量扫描；含插值的动态模板
     无法静态解析，会打印一条 WARN 到 stderr 并跳过（不静默漏掉）。
   - 参数不是单个静态字面量、且含字符串外 `+` 或模板表达式（`${...}`）的拼接式
     调用同样打印一条 `WARN: non-literal translate argument at file:line` 并跳过；
     WARN 不改变退出码（仍为 0），只提醒不要重新引入拼接式 translate。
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

# 静态 translate 参数：去掉前导/尾随空白后恰好是一个字符串字面量
STATIC_TRANSLATE_ARG_PATTERN = re.compile(
    r"^\s*"
    r"(?:"
    r"'((?:[^'\\]|\\.)*)'"
    r'|"((?:[^"\\]|\\.)*)"'
    r"|`((?:[^`\\]|\\.)*)`"
    r")"
    r"\s*\Z",
    re.S,
)

# 所有 translate 调用（含参数不是单个静态字面量的情况），用于对拼接式 / 模板表达式参数报 WARN
TRANSLATE_CALL_PATTERN = re.compile(r"L10n\s*\.\s*translate\s*\(")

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


def _snippet(text, start, end):
    snippet = text[start:end].replace('\n', ' ')
    if len(snippet) > 80:
        snippet = snippet[:77] + '...'
    return snippet


def _skip_string(text, i):
    """i 指向引号，返回字符串结束后的下标（处理转义）。"""
    quote = text[i]
    i += 1
    while i < len(text):
        c = text[i]
        if c == '\\' and i + 1 < len(text):
            i += 2
            continue
        if c == quote:
            return i + 1
        i += 1
    return i


def _mask_source(text):
    """状态机剥离注释与字符串字面量，返回 (no_comments, code, string_spans)。

    - no_comments：注释替换成空格（保留换行），字符串字面量原样保留（给 const 扫描用）；
    - code：注释与字符串字面量（含引号）都替换成空格（保留换行），只留可执行代码，
      给 translate 调用定位用，避免把注释 / 字符串里的文本当成真实调用；
    - 三者下标与原文严格对齐（按字符位置替换，不改变长度 / 换行）。
    """
    n = len(text)
    no_comments = list(text)
    code = list(text)
    spans = []
    i = 0
    while i < n:
        c = text[i]
        if c == '/' and i + 1 < n and text[i + 1] == '/':
            j = text.find('\n', i + 2)
            if j < 0:
                j = n
            for k in range(i, j):
                no_comments[k] = ' '
                code[k] = ' '
            i = j
            continue
        if c == '/' and i + 1 < n and text[i + 1] == '*':
            close = text.find('*/', i + 2)
            j = n if close < 0 else close + 2
            for k in range(i, j):
                if text[k] != '\n':
                    no_comments[k] = ' '
                    code[k] = ' '
            i = j
            continue
        if c in ("'", '"', '`'):
            quote = c
            start = i
            i += 1
            while i < n:
                ch = text[i]
                if ch == '\\' and i + 1 < n:
                    i += 2
                    continue
                if ch == quote:
                    i += 1
                    break
                if ch == '\n' and quote != '`':
                    # 未闭合的单/双引号串：到行尾为止，避免吞掉后续代码
                    break
                i += 1
            spans.append((start, i))
            for k in range(start, i):
                if text[k] != '\n':
                    code[k] = ' '
            continue
        i += 1
    return ''.join(no_comments), ''.join(code), spans


def _call_span(code, open_paren):
    """在已掩掉字符串/注释的 code 上匹配括号，返回 (arg_start, arg_end, call_end)。"""
    depth = 0
    i = open_paren
    while i < len(code):
        c = code[i]
        if c == '(':
            depth += 1
        elif c == ')':
            depth -= 1
            if depth == 0:
                return open_paren + 1, i, i + 1
        i += 1
    return open_paren + 1, len(code), len(code)


def _is_non_literal_argument(arg):
    """参数里是否出现字符串外的 '+' 或模板表达式（${...}）。

    普通动态 key（如 this.label / L10N_KEY_X / fn()）不算：它们本来就不需要静态清单，
    也不会被静态扫描计入，属于既有合法写法。
    """
    i = 0
    while i < len(arg):
        c = arg[i]
        if c in ("'", '"'):
            i = _skip_string(arg, i)
            continue
        if c == '`':
            end = _skip_string(arg, i)
            # 模板内部找未转义的 ${...} 插值
            k = i + 1
            while k < end - 1:
                if arg[k] == '\\' and k + 1 < end - 1:
                    k += 2
                    continue
                if arg[k] == '$' and k + 1 < end - 1 and arg[k + 1] == '{':
                    return True
                k += 1
            i = end
            continue
        if c == '/' and i + 1 < len(arg) and arg[i + 1] == '/':
            nl = arg.find('\n', i + 2)
            i = len(arg) if nl < 0 else nl
            continue
        if c == '/' and i + 1 < len(arg) and arg[i + 1] == '*':
            close = arg.find('*/', i + 2)
            i = len(arg) if close < 0 else close + 2
            continue
        if c == '+':
            return True
        i += 1
    return False


def scan_text(text, rel_path='<text>'):
    """扫描一段 ArkTS 源码里的 L10n.translate(...) 调用，返回 (keys, warnings)。

    - 静态字符串字面量：计入 keys；
    - 含 `${...}` 的模板表达式：跳过并 WARN（退出码仍 0）；
    - 参数里含字符串外 `+` 的拼接式调用：WARN 并跳过，绝不静默漏检。

    WARN 不是失败：用于提醒下一批接线不要重新引入拼接式 translate。
    """
    _no_comments, code, _spans = _mask_source(text)
    keys = []
    warnings = []
    for m in TRANSLATE_CALL_PATTERN.finditer(code):
        arg_start, arg_end, call_end = _call_span(code, m.end() - 1)
        arg = text[arg_start:arg_end]
        static = STATIC_TRANSLATE_ARG_PATTERN.match(arg)
        if static is not None:
            if static.group(1) is not None:
                raw = static.group(1)
            elif static.group(2) is not None:
                raw = static.group(2)
            else:
                raw = static.group(3)
                if _has_template_substitution(raw):
                    line = text.count('\n', 0, m.start()) + 1
                    warnings.append(
                        'WARN: skipped non-static L10n.translate template; '
                        'non-literal translate argument at %s:%d (%s); '
                        'use a static string literal so it can be checked'
                        % (rel_path, line, _snippet(text, m.start(), call_end))
                    )
                    continue
            keys.append(_unescape(raw))
            continue
        if _is_non_literal_argument(arg):
            line = text.count('\n', 0, m.start()) + 1
            warnings.append(
                'WARN: non-literal translate argument at %s:%d (%s); '
                'use a static string literal so it can be checked'
                % (rel_path, line, _snippet(text, m.start(), call_end))
            )
    return keys, warnings


def scan_const_text(text):
    """扫描 export const 字符串声明，返回文案常量 [(name, value), ...]。

    判定约定：只收集名字以 L10N_KEY_ 开头的声明（不限文件）；其余 export const
    字符串（颜色、缓存键、业务配置等）不是界面文案，不计入 used-keys。
    注释里的声明与字符串字面量里的伪声明不计入。
    """
    consts = []
    no_comments, _code, spans = _mask_source(text)
    for m in CONST_PATTERN.finditer(no_comments):
        if any(start <= m.start() < end for start, end in spans):
            continue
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
