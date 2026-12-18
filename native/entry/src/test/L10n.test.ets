import { describe, it, expect } from '@ohos/hypium';
import { EN, JA } from '../main/ets/settings/L10nTables';
import { TextTemplate } from '../main/ets/common/TextTemplate';
import { TaskStatus } from '../main/ets/common/TaskStatus';
import { L10N_USED_KEYS } from './L10nUsedKeys';

/** 表里所有 key（ArkTS 下 Object.keys 可用，返回 string[]） */
function keysOf(table: Record<string, string>): string[] {
  return Object.keys(table);
}

/** 模板里出现的字符是否都属于「同一种语言」的标点：中文 / 日文用全角，英文用半角 */
function hasFullWidthPunct(s: string): boolean {
  return s.indexOf('：') >= 0 || s.indexOf('（') >= 0 || s.indexOf('）') >= 0 || s.indexOf('，') >= 0;
}

function hasAsciiPunct(s: string): boolean {
  return s.indexOf(':') >= 0 || s.indexOf('(') >= 0 || s.indexOf(')') >= 0;
}

export default function l10nTest() {
  describe('L10n', () => {
    it('en_and_ja_tables_have_identical_key_sets', 0, () => {
      const en: string[] = keysOf(EN);
      const ja: string[] = keysOf(JA);
      const missingInJa: string[] = [];
      const missingInEn: string[] = [];
      for (let i = 0; i < en.length; i++) {
        if (JA[en[i]] === undefined) {
          missingInJa.push(en[i]);
        }
      }
      for (let i = 0; i < ja.length; i++) {
        if (EN[ja[i]] === undefined) {
          missingInEn.push(ja[i]);
        }
      }
      // 缺一条就失败：漏 key 在英文 / 日文界面会静默回落成中文
      expect(missingInJa.join(' / ')).assertEqual('');
      expect(missingInEn.join(' / ')).assertEqual('');
      expect(en.length).assertEqual(ja.length);
    });

    it('every_translate_literal_has_en_and_ja_entries', 0, () => {
      // 静态扫 src/main 里 L10n.translate('...') 的字面量（由 tools/gen-l10n-used-keys.py 生成清单），
      // 任何一条缺英文或日文都失败——「停止中」「任务」这类漏翻译会被自动拦下。
      const missing: string[] = [];
      for (let i = 0; i < L10N_USED_KEYS.length; i++) {
        const k: string = L10N_USED_KEYS[i];
        if (EN[k] === undefined) {
          missing.push('EN:' + k);
        }
        if (JA[k] === undefined) {
          missing.push('JA:' + k);
        }
      }
      expect(missing.join(' / ')).assertEqual('');
      expect(L10N_USED_KEYS.length > 100).assertTrue();
    });

    it('task_status_labels_are_translatable', 0, () => {
      // 状态标签的源串必须都在表里（停止中 / 排队中曾经缺失）
      const statuses: string[] = ['FINISHED', 'RUNNING', 'FAILED', 'CANCELLED', 'STOPPING', 'READY'];
      for (let i = 0; i < statuses.length; i++) {
        const src: string = TaskStatus.labelSource(statuses[i]);
        expect(src.length > 0).assertTrue();
        expect(EN[src] === undefined).assertFalse();
        expect(JA[src] === undefined).assertFalse();
      }
      expect(TaskStatus.labelSource('STOPPING')).assertEqual('停止中');
      expect(TaskStatus.labelSource('READY')).assertEqual('排队中');
      // 未知状态返回空串，调用方按服务端原文显示（不把服务端字符串丢进翻译表）
      expect(TaskStatus.labelSource('SOMETHING_NEW')).assertEqual('');
    });

    it('job_message_brackets_match_language_in_en', 0, () => {
      // 英文界面：开括号、闭合括号、冒号必须都是半角，不能出现 "Failed：name (job #123）" 这种混排
      const head: string = TextTemplate.fill(EN['操作失败（{0}）'], ['FAILED']);
      expect(head).assertEqual('Failed (FAILED)');
      const line: string = TextTemplate.fill(EN['{0}：{1}（任务 #{2}）'], [head, 'avbase', '123']);
      expect(line).assertEqual('Failed (FAILED): avbase (job #123)');
      expect(hasFullWidthPunct(line)).assertFalse();
      // 括号成对：左括号数与右括号数相等
      expect(line.split('(').length - 1).assertEqual(2);
      expect(line.split(')').length - 1).assertEqual(2);
    });

    it('job_message_brackets_match_language_in_ja', 0, () => {
      // 日文界面：全角括号与全角冒号，同样不能混排
      const head: string = TextTemplate.fill(JA['操作失败（{0}）'], ['FAILED']);
      expect(head).assertEqual('失敗（FAILED）');
      const line: string = TextTemplate.fill(JA['{0}：{1}（任务 #{2}）'], [head, 'avbase', '123']);
      expect(line).assertEqual('失敗（FAILED）：avbase（タスク #123）');
      expect(hasAsciiPunct(line.replace('#', ''))).assertFalse();
      expect(line.split('（').length - 1).assertEqual(2);
      expect(line.split('）').length - 1).assertEqual(2);
    });

    it('unconfirmed_job_message_is_paired_in_both_languages', 0, () => {
      const enLine: string = TextTemplate.fill(EN['操作已提交，状态未确认（任务 #{0}）'], ['7']);
      expect(enLine).assertEqual('Submitted, status unconfirmed (job #7)');
      expect(hasFullWidthPunct(enLine)).assertFalse();
      const jaLine: string = TextTemplate.fill(JA['操作已提交，状态未确认（任务 #{0}）'], ['7']);
      expect(jaLine).assertEqual('送信済み、状態未確認（タスク #7）');
      expect(jaLine.split('（').length - 1).assertEqual(1);
      expect(jaLine.split('）').length - 1).assertEqual(1);
    });

    it('load_failed_prefix_is_paired_in_both_languages', 0, () => {
      const enLine: string = TextTemplate.fill(EN['加载失败：{0}'], ['boom']);
      expect(enLine).assertEqual('Load failed: boom');
      expect(hasFullWidthPunct(enLine)).assertFalse();
      const jaLine: string = TextTemplate.fill(JA['加载失败：{0}'], ['boom']);
      expect(jaLine).assertEqual('読み込み失敗：boom');
    });
  });
}
