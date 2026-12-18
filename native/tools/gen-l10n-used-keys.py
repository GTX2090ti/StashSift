#!/usr/bin/env python3
"""静态扫描 src/main 下所有 L10n.translate('...') 字面量，生成单测用的 key 清单。

用法（在 native/ 下）：
    python tools/gen-l10n-used-keys.py

输出：entry/src/test/L10nUsedKeys.ets（按出现顺序去重的字符串数组）。
L10n.test.ets 用它与 EN / JA 表比对：漏一条就失败。
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MAIN = os.path.join(ROOT, 'entry', 'src', 'main')
OUT = os.path.join(ROOT, 'entry', 'src', 'test', 'L10nUsedKeys.ets')

PATTERN = re.compile(r"L10n\.translate\('((?:[^'\\]|\\.)*)'\)")


def collect():
    seen = []
    seen_set = set()
    for dirpath, _dirnames, filenames in os.walk(MAIN):
        for name in sorted(filenames):
            if not name.endswith('.ets'):
                continue
            path = os.path.join(dirpath, name)
            with open(path, encoding='utf-8') as f:
                text = f.read()
            for m in PATTERN.finditer(text):
                key = m.group(1).replace("\\'", "'")
                if key not in seen_set:
                    seen_set.add(key)
                    seen.append(key)
    return seen


def main():
    keys = collect()
    lines = [
        '/**',
        ' * 自动生成，请勿手改：python tools/gen-l10n-used-keys.py',
        ' *',
        ' * src/main 下所有 L10n.translate(\'...\') 的字面量 key（按出现顺序去重）。',
        ' * L10n.test.ets 用它校验 EN / JA 表覆盖完整。',
        ' */',
        'export const L10N_USED_KEYS: string[] = [',
    ]
    for k in keys:
        lines.append("  '" + k.replace("'", "\\'") + "',")
    lines.append('];')
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    print('wrote %d keys to %s' % (len(keys), OUT))
    return 0


if __name__ == '__main__':
    sys.exit(main())
