#!/usr/bin/env python3
"""扫描 src/main 自动生成「硬编码中文清单」台账。

用法（在 native/ 下）：
    python tools/gen-hardcoded-cn-report.py            # 重新生成 docs/l10n-hardcoded-cn.md
    python tools/gen-hardcoded-cn-report.py --check    # 只校验台账是否最新（不写文件）
    python tools/gen-hardcoded-cn-report.py -o out.md  # 写到指定路径

扫描口径（与台账头部一致）：
- 扫描 `entry/src/main/ets/**/*.ets`；
- 排除 `settings/L10nTables.ets`（词表）与 `common/L10nKeys.ets`（集中常量）；
- 状态机剥离 `//` 行注释与 `/* ... */` 块注释；
- 提取所有单引号 / 双引号 / 反引号字符串字面量；
- 只保留包含 CJK 统一表意文字（U+4E00–U+9FFF）的字面量；
- 直接作为 `L10n.translate(...)` 参数的字面量 key 视为「已走 L10n」，不计入硬编码；
- 其余一律计入。

因此每轮把新接线项迁到 `L10n.translate` / `L10N_KEY_*` 后，直接重跑本脚本即可，
不需要手工维护台账，也不会再把「已接线项」留在清单 B 里。
"""
import os
import re
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MAIN = os.path.join(ROOT, 'entry', 'src', 'main', 'ets')
DEFAULT_OUT = os.path.join(ROOT, 'docs', 'l10n-hardcoded-cn.md')

EXCLUDED_FILES = {'L10nTables.ets', 'L10nKeys.ets'}
CJK = re.compile(r'[\u4e00-\u9fff]')
TRANSLATE_LITERAL = re.compile(
    r"L10n\s*\.\s*translate\s*\(\s*"
    r"(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\"|`((?:[^`\\]|\\.)*)`)"
    r"\s*\)",
    re.S,
)

_ESCAPES = {
    'n': '\n', 't': '\t', 'r': '\r', '\\': '\\',
    "'": "'", '"': '"', '`': '`', '$': '$',
}


def _unescape(raw):
    out = []
    i = 0
    while i < len(raw):
        c = raw[i]
        if c == '\\' and i + 1 < len(raw):
            out.append(_ESCAPES.get(raw[i + 1], raw[i + 1]))
            i += 2
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def _extract_literals(text):
    """状态机剥离注释并提取字符串字面量：[(start, end, line, raw, quote)]。"""
    literals = []
    i = 0
    n = len(text)
    line = 1
    while i < n:
        c = text[i]
        if c == '\n':
            line += 1
            i += 1
            continue
        if c == '/' and i + 1 < n and text[i + 1] == '/':
            nl = text.find('\n', i + 2)
            i = n if nl < 0 else nl
            continue
        if c == '/' and i + 1 < n and text[i + 1] == '*':
            close = text.find('*/', i + 2)
            if close < 0:
                break
            line += text.count('\n', i, close + 2)
            i = close + 2
            continue
        if c in ("'", '"', '`'):
            quote = c
            start = i
            start_line = line
            i += 1
            raw = []
            while i < n:
                ch = text[i]
                if ch == '\\' and i + 1 < n:
                    raw.append(ch)
                    raw.append(text[i + 1])
                    i += 2
                    continue
                if ch == quote:
                    i += 1
                    break
                if ch == '\n':
                    line += 1
                raw.append(ch)
                i += 1
            literals.append((start, i, start_line, ''.join(raw), quote))
            continue
        i += 1
    return literals


def _translate_literal_spans(text):
    """所有直接作为 translate 参数的字面量内容区间（不含两侧引号）。"""
    spans = set()
    for m in TRANSLATE_LITERAL.finditer(text):
        if m.group(1) is not None:
            spans.add(m.span(1))
        elif m.group(2) is not None:
            spans.add(m.span(2))
        else:
            spans.add(m.span(3))
    return spans


def scan():
    """返回 [(rel_path, [(line, col, value), ...]), ...]，按数量降序、路径升序。"""
    result = []
    for dirpath, dirnames, filenames in os.walk(MAIN):
        dirnames.sort()
        for name in sorted(filenames):
            if not name.endswith('.ets') or name in EXCLUDED_FILES:
                continue
            path = os.path.join(dirpath, name)
            with open(path, encoding='utf-8') as f:
                text = f.read()
            rel = os.path.relpath(path, MAIN).replace('\\', '/')
            excluded = _translate_literal_spans(text)
            entries = []
            for start, end, line, raw, _quote in _extract_literals(text):
                if (start + 1, end - 1) in excluded:
                    continue
                value = _unescape(raw)
                if CJK.search(value):
                    col = start - text.rfind('\n', 0, start)
                    entries.append((line, col, value))
            if entries:
                result.append((rel, entries))
    result.sort(key=lambda item: (-len(item[1]), item[0]))
    return result


def _display(value):
    return value.replace('\\', '\\\\').replace('\n', '\\n').replace('\t', '\\t').replace('\r', '\\r').replace('`', '\\`')


def render(result):
    total = sum(len(entries) for _rel, entries in result)
    lines = [
        '# StashSift — 硬编码中文清单',
        '',
        '- 本文件由 `python tools/gen-hardcoded-cn-report.py` 自动生成，请勿手改；在 `native/` 下运行即可刷新。',
        '- 扫描范围：`entry/src/main/ets/**/*.ets`（排除 `settings/L10nTables.ets` 与 `common/L10nKeys.ets`，前者是词表、后者是集中常量）。',
        '- 扫描口径：状态机剥离 `//` 与 `/* ... */` 注释后提取所有单引号 / 双引号 / 反引号字符串字面量；取其中包含 CJK 统一表意文字（U+4E00–U+9FFF）的字面量；直接作为 `L10n.translate(...)` 参数的字面量 key 视为「已走 L10n」，不计入硬编码；其余一律计入。',
        '- 说明：已接入 `L10n.translate(...)` 或 `L10N_KEY_*` 常量的文案不会再列在下面（每轮重跑本脚本即可把已接线项从清单中移除）。',
        '- 当前：%d 个文件 / %d 处。' % (len(result), total),
        '',
        '## 未清硬编码中文（按文件分组，按数量降序）',
        '',
    ]
    for rel, entries in result:
        lines.append('### `%s`（%d 处）' % (rel, len(entries)))
        lines.append('')
        for line, _col, value in entries:
            lines.append('- `%s:%d` — `%s`' % (rel, line, _display(value)))
        lines.append('')
    return '\n'.join(lines)


def main(argv=None):
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding='utf-8', errors='replace')
        except Exception:
            pass
    args = sys.argv[1:] if argv is None else argv
    out = DEFAULT_OUT
    check = False
    i = 0
    while i < len(args):
        if args[i] in ('--check',):
            check = True
        elif args[i] in ('-o', '--output') and i + 1 < len(args):
            i += 1
            out = os.path.abspath(args[i])
        elif args[i] in ('-h', '--help'):
            print(__doc__)
            return 0
        else:
            print('unknown argument: %s' % args[i], file=sys.stderr)
            return 2
        i += 1

    content = render(scan())
    if check:
        existing = ''
        if os.path.exists(out):
            with open(out, encoding='utf-8') as f:
                existing = f.read()
        if existing == content:
            print('OK: %s is up to date' % os.path.relpath(out, ROOT).replace('\\', '/'))
            return 0
        print('ERROR: %s is out of date; run: python tools/gen-hardcoded-cn-report.py' %
              os.path.relpath(out, ROOT).replace('\\', '/'))
        return 1

    parent = os.path.dirname(out)
    if parent and not os.path.isdir(parent):
        os.makedirs(parent, exist_ok=True)
    # 先写临时文件再替换，避免中断留下半截台账
    fd, tmp = tempfile.mkstemp(prefix='l10n-report-', dir=parent or None)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as f:
            f.write(content)
        os.replace(tmp, out)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)
    total = sum(len(entries) for _rel, entries in scan())
    print('wrote %d files / %d occurrences to %s' %
          (content.count('### `'), total, os.path.relpath(out, ROOT).replace('\\', '/')))
    return 0


if __name__ == '__main__':
    sys.exit(main())
