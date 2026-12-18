import { describe, it, expect } from '@ohos/hypium';
import { TextTemplate } from '../main/ets/common/TextTemplate';

export default function textTemplateTest() {
  describe('TextTemplate', () => {
    it('fills_placeholders_in_order', 0, () => {
      expect(TextTemplate.fill('{0} / {1}', ['a', 'b'])).assertEqual('a / b');
      expect(TextTemplate.fill('{0}：{1}（任务 #{2}）', ['失败', 'pkg', '42']))
        .assertEqual('失败：pkg（任务 #42）');
    });

    it('repeats_same_placeholder_everywhere', 0, () => {
      expect(TextTemplate.fill('{0}-{0}', ['x'])).assertEqual('x-x');
    });

    it('missing_values_are_rendered_as_empty', 0, () => {
      expect(TextTemplate.fill('{0}|{1}', ['a'])).assertEqual('a|{1}');
      expect(TextTemplate.fill('{0}', [''])).assertEqual('');
    });

    it('no_values_or_no_placeholder_returns_template', 0, () => {
      expect(TextTemplate.fill('plain', [])).assertEqual('plain');
      expect(TextTemplate.fill('', ['x'])).assertEqual('');
      expect(TextTemplate.fill('no token', ['x'])).assertEqual('no token');
    });

    it('keeps_brackets_from_template_only', 0, () => {
      // 括号与冒号来自模板本身，填充值不会引入另一半
      const out: string = TextTemplate.fill('(job #{0})', ['9']);
      expect(out).assertEqual('(job #9)');
      expect(out.split('(').length - 1).assertEqual(1);
      expect(out.split(')').length - 1).assertEqual(1);
    });
  });
}
