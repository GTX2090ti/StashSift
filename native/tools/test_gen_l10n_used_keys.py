#!/usr/bin/env python3
"""gen-l10n-used-keys.py 扫描边界的单元测试（标准库 unittest）。

运行（在 native/ 下）：python -m unittest discover -s tools -p "test_*.py" -v
"""
import importlib.util
import os
import re
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
GEN_PATH = os.path.join(HERE, 'gen-l10n-used-keys.py')

_spec = importlib.util.spec_from_file_location('gen_l10n_used_keys', GEN_PATH)
gen = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gen)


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

    def test_escaped_quotes_are_unescaped(self):
        text = r"""L10n.translate('it\'s')
L10n.translate("say \"hi\"")"""
        keys, _ = gen.scan_text(text)
        self.assertEqual(keys, ["it's", 'say "hi"'])


class ConstScannerTest(unittest.TestCase):
    def test_const_variants_with_semicolon_no_type_lowercase(self):
        text = "\n".join([
            "export const UPPER_WITH_TYPE: string = '有类型'",
            "export const WITH_SEMICOLON: string = '带分号';",
            "export const NO_TYPE = '省类型';",
            "export const lower_start: string = '小写开头';",
            "export const lowerNoType = \"双引号常量\"; // trailing comment",
            "export const NOT_STRING: string[] = ['不算']",
        ]) + "\n"
        consts = gen.scan_const_text(text)
        self.assertEqual(
            consts,
            [
                ('UPPER_WITH_TYPE', '有类型'),
                ('WITH_SEMICOLON', '带分号'),
                ('NO_TYPE', '省类型'),
                ('lower_start', '小写开头'),
                ('lowerNoType', '双引号常量'),
            ],
        )

    def test_real_constants_file_all_collected(self):
        with open(gen.KEYS_CONST_FILE, encoding='utf-8') as f:
            text = f.read()
        declared = re.findall(
            r'^[ \t]*export\s+const\s+([A-Za-z_$][A-Za-z0-9_$]*)\s*(?::\s*string\s*)?=',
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


if __name__ == '__main__':
    unittest.main()
