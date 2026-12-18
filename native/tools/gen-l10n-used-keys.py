#!/usr/bin/env python3
"""生成单测用的 L10n key 清单，并提供 --check 护栏。

用法（在 native/ 下）：
    python tools/gen-l10n-used-keys.py           # 重新生成 entry/src/test/L10nUsedKeys.ets
    python tools/gen-l10n-used-keys.py --check   # 只校验生成物是否最新（不写仓库文件）

扫描两部分：
1. src/main 下所有 L10n.translate('...') 的单引号字面量；
2. common/L10nKeys.ets 里的动态 key 常量（`export const NAME: string = '...'`）。

输出：entry/src/test/L10nUsedKeys.ets（按出现顺序去重的字符串数组）。
L10n.test.ets 用它与 EN / JA 表比对：漏一条就失败。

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
KEYS_CONST_FILE = os.path.join(MAIN, 'ets', 'common', 'L10nKeys.ets')
OUT = os.path.join(ROOT, 'entry', 'src', 'test', 'L10nUsedKeys.ets')

PATTERN = re.compile(r"L10n\.translate\('((?:[^'\\]|\\.)*)'\)")
CONST_PATTERN = re.compile(
    r"^export const [A-Z][A-Z0-9_]*: string = '((?:[^'\\]|\\.)*)'\s*$", re.M)


def _unescape(raw):
    return raw.replace("\\'", "'")


def _add_key(seen, seen_set, key):
    if key not in seen_set:
        seen_set.add(key)
        seen.append(key)


def collect():
    seen = []
    seen_set = set()
    # 目录与文件都排序，保证不同机器 / 文件系统上的输出顺序稳定（--check 可比对）
    for dirpath, dirnames, filenames in os.walk(MAIN):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith('.ets'):
                continue
            path = os.path.join(dirpath, name)
            with open(path, encoding='utf-8') as f:
                text = f.read()
            for m in PATTERN.finditer(text):
                _add_key(seen, seen_set, _unescape(m.group(1)))
    # 动态 key 常量文件：非 translate 字面量，单独扫描 export const ...: string = '...'
    if os.path.exists(KEYS_CONST_FILE):
        with open(KEYS_CONST_FILE, encoding='utf-8') as f:
            const_text = f.read()
        for m in CONST_PATTERN.finditer(const_text):
            _add_key(seen, seen_set, _unescape(m.group(1)))
    return seen


def render(keys):
    lines = [
        '/**',
        ' * 自动生成，请勿手改：python tools/gen-l10n-used-keys.py',
        ' *',
        ' * src/main 下所有 L10n.translate(\'...\') 的字面量 key 与 common/L10nKeys.ets',
        ' * 的动态 key 常量（按出现顺序去重）。',
        ' * L10n.test.ets 用它校验 EN / JA 表覆盖完整；',
        ' * 真正的「忘跑生成器」护栏是 python tools/gen-l10n-used-keys.py --check。',
        ' */',
        'export const L10N_USED_KEYS: string[] = [',
    ]
    for k in keys:
        lines.append("  '" + k.replace("'", "\\'") + "',")
    lines.append('];')
    return '\n'.join(lines) + '\n'


def check():
    keys = collect()
    expected = render(keys)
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
            print('OK: L10nUsedKeys.ets is up to date (%d keys)' % len(keys))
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
    args = sys.argv[1:] if argv is None else argv
    if '--help' in args or '-h' in args:
        print(__doc__)
        return 0
    if '--check' in args:
        return check()
    keys = collect()
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(render(keys))
    print('wrote %d keys to %s' % (len(keys), OUT))
    return 0


if __name__ == '__main__':
    sys.exit(main())
