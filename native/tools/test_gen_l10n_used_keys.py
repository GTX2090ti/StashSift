#!/usr/bin/env python3
"""gen-l10n-used-keys.py 扫描边界的单元测试（标准库 unittest）。

运行（在 native/ 下）：python -m unittest discover -s tools -p "test_*.py" -v
"""
import contextlib
import importlib.util
import io
import os
import re
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
GEN_PATH = os.path.join(HERE, 'gen-l10n-used-keys.py')

_spec = importlib.util.spec_from_file_location('gen_l10n_used_keys', GEN_PATH)
gen = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gen)


def _write_file(root, rel, content):
    path = os.path.join(root, *rel.split('/'))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(content)


def _make_project(files):
    root = tempfile.mkdtemp(prefix='l10n-gen-test-')
    os.makedirs(os.path.join(root, 'entry', 'src', 'test'), exist_ok=True)
    for rel, content in files.items():
        _write_file(root, rel, content)
    return root


@contextlib.contextmanager
def _point_project(root):
    old = (gen.ROOT, gen.MAIN, gen.OUT)
    gen.ROOT = root
    gen.MAIN = os.path.join(root, 'entry', 'src', 'main')
    gen.OUT = os.path.join(root, 'entry', 'src', 'test', 'L10nUsedKeys.ets')
    try:
        yield
    finally:
        gen.ROOT, gen.MAIN, gen.OUT = old


def _run_gen(root, args=None):
    out, err = io.StringIO(), io.StringIO()
    with _point_project(root):
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            rc = gen.main([] if args is None else args)
    return rc, out.getvalue(), err.getvalue()


class TranslateScannerTest(unittest.TestCase):
    def test_single_and_double_quoted_translate(self):
        text = "L10n.translate('单引号')\nL10n.translate(\"双引号\")\n"
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['单引号', '双引号'])
        self.assertEqual(warnings, [])

    def test_translate_with_inner_whitespace(self):
        text = "L10n.translate(   '带空格'   )\nL10n . translate ( \"双引号 空格\" )"
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['带空格', '双引号 空格'])
        self.assertEqual(warnings, [])

    def test_translate_multiline_call(self):
        text = "const x = L10n.translate(\n  '跨行调用'\n)\n"
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['跨行调用'])
        self.assertEqual(warnings, [])

    def test_backtick_template_static(self):
        text = "L10n.translate(`静态模板`)\nL10n.translate( `带空格模板` )"
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['静态模板', '带空格模板'])
        self.assertEqual(warnings, [])

    def test_backtick_template_dynamic_is_skipped_with_warning(self):
        text = "const n = 1\nconst x = L10n.translate(`Hello ${n}`)\n"
        keys, warnings = gen.scan_text(text, 'sample.ets')
        self.assertEqual(keys, [])
        self.assertEqual(len(warnings), 1)
        self.assertIn('sample.ets:2', warnings[0])
        self.assertIn('skipped non-static', warnings[0])
        self.assertIn('non-literal translate argument', warnings[0])

    def test_escaped_quotes_are_unescaped(self):
        text = r"""L10n.translate('it\'s')
L10n.translate("say \"hi\"")"""
        keys, _ = gen.scan_text(text)
        self.assertEqual(keys, ["it's", 'say "hi"'])


class ConstScannerTest(unittest.TestCase):
    def test_const_variants_with_semicolon_no_type_lowercase(self):
        text = "\n".join([
            "export const L10N_KEY_UPPER_WITH_TYPE: string = '有类型'",
            "export const L10N_KEY_WITH_SEMICOLON: string = '带分号';",
            "export const L10N_KEY_NO_TYPE = '省类型';",
            "export const L10N_KEY_lower_start: string = '小写开头';",
            "export const L10N_KEY_lowerNoType = \"双引号常量\"; // trailing comment",
            "export const L10N_KEY_NOT_STRING: string[] = ['不算']",
        ]) + "\n"
        consts = gen.scan_const_text(text)
        self.assertEqual(
            consts,
            [
                ('L10N_KEY_UPPER_WITH_TYPE', '有类型'),
                ('L10N_KEY_WITH_SEMICOLON', '带分号'),
                ('L10N_KEY_NO_TYPE', '省类型'),
                ('L10N_KEY_lower_start', '小写开头'),
                ('L10N_KEY_lowerNoType', '双引号常量'),
            ],
        )

    def test_non_key_export_const_strings_are_not_collected(self):
        # 普通业务常量（颜色/缓存键等）不能被当成文案 key 写进 used-keys，
        # 否则会污染 EN / JA 表的一致性断言。
        text = "\n".join([
            "export const L10N_KEY_REAL: string = '真正文案'",
            "export const HMS_BRAND: string = '#FF0A59F7'",
            "export const BUSINESS_KEY = '普通业务常量'",
            "export const lower_l10n_key = '不是文案前缀'",
        ]) + "\n"
        consts = gen.scan_const_text(text)
        self.assertEqual(consts, [('L10N_KEY_REAL', '真正文案')])

    def test_real_constants_files_all_collected(self):
        keys_const = os.path.join(gen.MAIN, 'ets', 'common', 'L10nKeys.ets')
        with open(keys_const, encoding='utf-8') as f:
            text = f.read()
        declared = re.findall(
            r'^[ \t]*export\s+const\s+(L10N_KEY_[A-Za-z0-9_$]*)\s*(?::\s*string\s*)?=',
            text, re.M)
        consts = gen.scan_const_text(text)
        keys, const_values, warnings = gen.collect_all()
        self.assertEqual(warnings, [])
        self.assertGreater(len(const_values), 0)
        self.assertEqual([name for name, _value in consts], declared)
        self.assertEqual(const_values, [value for _name, value in consts])
        # 每个常量值都同时进入 used keys，且生成结果与文件一致
        rendered = gen.render(keys, const_values)
        for value in const_values:
            self.assertIn(value, keys)
            self.assertIn("'" + value + "'", rendered)


class CheckNegativeTest(unittest.TestCase):
    """五类改动都必须被 --check 检出：退出码非 0 + diff 里出现该文案。"""

    BASELINE = {
        'entry/src/main/ets/pages/Sample.ets': "export const X = L10n.translate('基线文案')\n",
        'entry/src/main/ets/common/L10nKeys.ets': "export const L10N_KEY_BASE: string = '基线常量'\n",
    }

    def _assert_check_detects(self, mutate, probe, name):
        root = _make_project(self.BASELINE)
        try:
            rc, out, err = _run_gen(root)
            self.assertEqual(rc, 0, name + ': initial generate failed: ' + out + err)
            mutate(root)
            rc, out, err = _run_gen(root, ['--check'])
            self.assertNotEqual(rc, 0, name + ': --check should fail')
            self.assertIn(probe, out, name + ': diff should contain the new copy')
            self.assertIn('(generated)', out, name + ': expected unified diff')
        finally:
            import shutil
            shutil.rmtree(root, ignore_errors=True)

    def test_check_detects_double_quoted_translate(self):
        def mutate(root):
            _write_file(root, 'entry/src/main/ets/pages/Sample.ets',
                        "export const X = L10n.translate(\"双引号探针\")\n")
        self._assert_check_detects(mutate, '双引号探针', 'double quote')

    def test_check_detects_const_with_semicolon(self):
        def mutate(root):
            _write_file(root, 'entry/src/main/ets/common/L10nKeys.ets',
                        "export const L10N_KEY_BASE: string = '基线常量'\n"
                        "export const L10N_KEY_SEMI: string = '带分号探针';\n")
        self._assert_check_detects(mutate, '带分号探针', 'semicolon')

    def test_check_detects_const_without_type_annotation(self):
        def mutate(root):
            _write_file(root, 'entry/src/main/ets/common/L10nKeys.ets',
                        "export const L10N_KEY_BASE: string = '基线常量'\n"
                        "export const L10N_KEY_NO_TYPE = '缺类型探针'\n")
        self._assert_check_detects(mutate, '缺类型探针', 'no type')

    def test_check_detects_multiline_translate_call(self):
        def mutate(root):
            _write_file(root, 'entry/src/main/ets/pages/Sample.ets',
                        "export const X = L10n.translate(\n  '跨行探针'\n)\n")
        self._assert_check_detects(mutate, '跨行探针', 'multiline')

    def test_check_detects_const_outside_l10n_keys_file(self):
        def mutate(root):
            _write_file(root, 'entry/src/main/ets/common/OtherKeys.ets',
                        "export const L10N_KEY_OTHER_PLACE: string = '外部文件探针'\n")
            _write_file(root, 'entry/src/main/ets/pages/Sample.ets',
                        "export const X = L10n.translate(L10N_KEY_OTHER_PLACE)\n")
        self._assert_check_detects(mutate, '外部文件探针', 'other file')


class SkipSummaryTest(unittest.TestCase):
    def test_check_stdout_summarizes_skipped_non_static_templates(self):
        root = _make_project({
            'entry/src/main/ets/pages/Sample.ets': (
                "export const A = L10n.translate('静态文案')\n"
                "export const B = L10n.translate(`Hello ${n}`)\n"
                "export const C = L10n.translate(`Hi ${m}`)\n"
            ),
        })
        try:
            rc, out, err = _run_gen(root)
            self.assertEqual(rc, 0, out + err)
            self.assertIn('skipped 2 non-static templates', out)
            self.assertEqual(err.count('skipped non-static'), 2)

            rc, out, err = _run_gen(root, ['--check'])
            self.assertEqual(rc, 0, 'skipping is not a failure: ' + out + err)
            self.assertIn('WARN: skipped 2 non-static templates', out)
            self.assertEqual(err.count('skipped non-static'), 2)
        finally:
            import shutil
            shutil.rmtree(root, ignore_errors=True)

    def test_check_reports_zero_skipped_when_all_static(self):
        root = _make_project({
            'entry/src/main/ets/pages/Sample.ets': "export const A = L10n.translate('静态文案')\n",
        })
        try:
            rc, out, err = _run_gen(root)
            self.assertEqual(rc, 0, out + err)
            rc, out, err = _run_gen(root, ['--check'])
            self.assertEqual(rc, 0, out + err)
            self.assertIn('skipped 0 non-static templates', out)
        finally:
            import shutil
            shutil.rmtree(root, ignore_errors=True)


class NonLiteralTranslateTest(unittest.TestCase):
    """拼接式 / 模板表达式参数必须出 WARN，且绝不能计入 used-keys。"""

    def test_concat_argument_warns_and_is_not_a_key(self):
        text = "const x = L10n.translate('前缀' + name)\n"
        keys, warnings = gen.scan_text(text, 'sample.ets')
        self.assertEqual(keys, [])
        self.assertEqual(len(warnings), 1)
        self.assertIn('non-literal translate argument', warnings[0])
        self.assertIn('sample.ets:1', warnings[0])

    def test_concat_of_two_literals_warns_and_is_not_a_key(self):
        text = "L10n.translate('前缀' + '后缀')\n"
        keys, warnings = gen.scan_text(text, 'sample.ets')
        self.assertEqual(keys, [])
        self.assertEqual(len(warnings), 1)
        self.assertIn('non-literal translate argument at sample.ets:1', warnings[0])

    def test_template_expression_plus_concat_warns(self):
        text = "const n = 1\nL10n.translate(`Hello ${n}` + '!')\n"
        keys, warnings = gen.scan_text(text, 'sample.ets')
        self.assertEqual(keys, [])
        self.assertEqual(len(warnings), 1)
        self.assertIn('non-literal translate argument at sample.ets:2', warnings[0])

    def test_dynamic_identifier_argument_is_not_warned(self):
        # 变量 / 常量 / 属性访问是既有的合法动态 key 写法，不应对它们刷 WARN。
        text = "\n".join([
            "L10n.translate(L10N_KEY_X)",
            "L10n.translate(def.label)",
            "L10n.translate(this.titles[index])",
        ]) + "\n"
        keys, warnings = gen.scan_text(text, 'sample.ets')
        self.assertEqual(keys, [])
        self.assertEqual(warnings, [])

    def test_check_exit_zero_and_key_excluded_for_concat(self):
        root = _make_project({
            'entry/src/main/ets/pages/Sample.ets': (
                "export const A = L10n.translate('静态文案')\n"
                "export const B = L10n.translate('前缀' + '后缀')\n"
            ),
        })
        try:
            rc, out, err = _run_gen(root)
            self.assertEqual(rc, 0, out + err)
            with open(os.path.join(root, 'entry', 'src', 'test', 'L10nUsedKeys.ets'),
                      encoding='utf-8') as f:
                generated = f.read()
            self.assertIn("'静态文案'", generated)
            self.assertNotIn('前缀', generated)
            self.assertIn('non-literal translate argument at entry/src/main/ets/pages/Sample.ets:2', err)

            # --check 也应是 WARN 而非失败（退出码 0），且生成物不含拼接文案 key
            rc, out, err = _run_gen(root, ['--check'])
            self.assertEqual(rc, 0, out + err)
            self.assertIn('non-literal translate argument', err)
        finally:
            import shutil
            shutil.rmtree(root, ignore_errors=True)


class CommentAndStringMaskTest(unittest.TestCase):
    """注释与字符串字面量里的 L10n.translate 不能被收成 key；真实调用不能被误剥。"""

    def test_translate_in_line_and_block_comments_not_collected(self):
        text = (
            "// L10n.translate('行注释伪key')\n"
            "/* L10n.translate('块注释伪key') */\n"
            "/*\n * L10n.translate('多行块注释伪key')\n */\n"
            "const x = L10n.translate('真实key')\n"
        )
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['真实key'])
        self.assertEqual(warnings, [])

    def test_translate_inside_string_literal_not_collected(self):
        text = (
            "const a = \"L10n.translate('双引号串内伪key')\"\n"
            "const b = 'L10n.translate(\"单引号串内伪key\")'\n"
            "const c = `L10n.translate('模板串内伪key')`\n"
            "const x = L10n.translate('真实key')\n"
        )
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['真实key'])
        self.assertEqual(warnings, [])

    def test_real_code_translate_is_not_stripped_by_mask(self):
        # 正向用例：注释/字符串掩码不能误伤真实代码里的 translate 调用
        text = (
            "// 注释\n"
            "const label = L10n.translate('正向真实文案')\n"
            "const other = L10n.translate(\"双引号正向\")\n"
        )
        keys, warnings = gen.scan_text(text)
        self.assertEqual(keys, ['正向真实文案', '双引号正向'])
        self.assertEqual(warnings, [])

    def test_const_in_comment_or_string_not_collected(self):
        text = (
            "// export const L10N_KEY_FAKE_LINE = '行注释伪常量'\n"
            "/* export const L10N_KEY_FAKE_BLOCK = '块注释伪常量' */\n"
            "const s = `\n"
            "export const L10N_KEY_FAKE_STRING = '字符串内伪常量'\n"
            "`\n"
            "export const L10N_KEY_REAL = '真实常量'\n"
        )
        consts = gen.scan_const_text(text)
        self.assertEqual(consts, [('L10N_KEY_REAL', '真实常量')])


if __name__ == '__main__':
    unittest.main()
