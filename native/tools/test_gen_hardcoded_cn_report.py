#!/usr/bin/env python3
"""gen-hardcoded-cn-report.py 的单元测试（标准库 unittest）。

运行（在 native/ 下）：python -m unittest discover -s tools -p "test_*.py" -v
"""
import contextlib
import importlib.util
import io
import os
import shutil
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPORT_PATH = os.path.join(HERE, 'gen-hardcoded-cn-report.py')

_spec = importlib.util.spec_from_file_location('gen_hardcoded_cn_report', REPORT_PATH)
report = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(report)


def _write_file(root, rel, content):
    path = os.path.join(root, *rel.split('/'))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(content)


def _make_project(files):
    root = tempfile.mkdtemp(prefix='hardcoded-report-test-')
    for rel, content in files.items():
        _write_file(root, rel, content)
    return root


@contextlib.contextmanager
def _point_project(root):
    old = (report.ROOT, report.MAIN, report.DEFAULT_OUT)
    report.ROOT = root
    report.MAIN = os.path.join(root, 'entry', 'src', 'main', 'ets')
    report.DEFAULT_OUT = os.path.join(root, 'docs', 'l10n-hardcoded-cn.md')
    try:
        yield
    finally:
        report.ROOT, report.MAIN, report.DEFAULT_OUT = old


def _run_report(root, args=None):
    out, err = io.StringIO(), io.StringIO()
    with _point_project(root):
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            rc = report.main([] if args is None else args)
    return rc, out.getvalue(), err.getvalue()


class HardcodedScannerTest(unittest.TestCase):
    def _scan(self, files):
        root = _make_project(files)
        try:
            with _point_project(root):
                return report.scan()
        finally:
            shutil.rmtree(root, ignore_errors=True)

    def test_cjk_literal_is_collected(self):
        result = self._scan({
            'entry/src/main/ets/pages/Sample.ets': "const a = '加载失败'\n",
        })
        self.assertEqual(len(result), 1)
        rel, entries = result[0]
        self.assertEqual(rel, 'pages/Sample.ets')
        self.assertEqual([e[2] for e in entries], ['加载失败'])

    def test_fullwidth_punctuation_only_literal_is_collected(self):
        result = self._scan({
            'entry/src/main/ets/pages/Sample.ets': (
                "const a = '（'\n"
                "const b = '：'\n"
                "const c = '；'\n"
                "const d = '　'\n"
                "const e = '」？'\n"
                "const f = '/100）'\n"
            ),
        })
        self.assertEqual(len(result), 1)
        values = [e[2] for e in result[0][1]]
        self.assertEqual(values, ['（', '：', '；', '　', '」？', '/100）'])

    def test_ascii_only_literals_are_not_collected(self):
        result = self._scan({
            'entry/src/main/ets/pages/Sample.ets': (
                "const a = 'hello'\n"
                "const b = '/100'\n"
                "const c = 'HTTP ' + code + ':' + text\n"
            ),
        })
        self.assertEqual(result, [])

    def test_translate_literal_is_excluded(self):
        result = self._scan({
            'entry/src/main/ets/pages/Sample.ets': "const a = L10n.translate('（')\n",
        })
        self.assertEqual(result, [])

    def test_concat_literals_are_classified_separately(self):
        result = self._scan({
            'entry/src/main/ets/pages/Sample.ets': (
                "const a = '独立字面量'\n"
                "const b = '前缀' + x + '：'\n"
            ),
        })
        entries = result[0][1]
        flags = {value: is_concat for _line, _col, value, is_concat in entries}
        self.assertEqual(flags, {'独立字面量': False, '前缀': True, '：': True})
        rendered = report.render(result)
        standalone_part, concat_part = rendered.split('## 二、拼接行')
        self.assertIn('独立字面量', standalone_part)
        self.assertNotIn('`前缀`', standalone_part)
        self.assertIn('`前缀`', concat_part)
        self.assertIn('`：`', concat_part)


class ReportCheckTest(unittest.TestCase):
    def setUp(self):
        self.root = _make_project({
            'entry/src/main/ets/pages/Sample.ets': "const a = '中文文案'\n",
        })
        self.addCleanup(shutil.rmtree, self.root, True)

    def test_check_passes_when_ledger_is_up_to_date(self):
        rc, out, err = _run_report(self.root)
        self.assertEqual(rc, 0, out + err)
        rc, out, err = _run_report(self.root, ['--check'])
        self.assertEqual(rc, 0, out + err)
        self.assertIn('OK:', out)

    def test_check_fails_when_ledger_is_stale(self):
        rc, out, err = _run_report(self.root)
        self.assertEqual(rc, 0, out + err)
        _write_file(
            self.root, 'entry/src/main/ets/pages/Sample.ets',
            "const a = '中文文案'\nconst b = '新增硬编码'\n")
        rc, out, err = _run_report(self.root, ['--check'])
        self.assertNotEqual(rc, 0)
        self.assertIn('out of date', out)

    def test_check_fails_when_only_fullwidth_literal_added(self):
        rc, out, err = _run_report(self.root)
        self.assertEqual(rc, 0, out + err)
        _write_file(
            self.root, 'entry/src/main/ets/pages/Sample.ets',
            "const a = '中文文案'\nconst b = prefix + '：'\n")
        rc, out, err = _run_report(self.root, ['--check'])
        self.assertNotEqual(rc, 0)
        self.assertIn('out of date', out)

    def test_check_fails_when_ledger_missing(self):
        rc, out, err = _run_report(self.root, ['--check'])
        self.assertNotEqual(rc, 0)
        self.assertIn('out of date', out)


if __name__ == '__main__':
    unittest.main()
