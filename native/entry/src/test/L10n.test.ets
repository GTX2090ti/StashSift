import { describe, it, expect } from '@ohos/hypium';
import { EN, JA } from '../main/ets/settings/L10nTables';
import { TextTemplate } from '../main/ets/common/TextTemplate';
import { TaskStatus } from '../main/ets/common/TaskStatus';
import { L10N_USED_KEYS, L10N_KEY_CONSTANTS } from './L10nUsedKeys';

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

/** 是否含 CJK 统一表意文字或全角标点（U+FF00–U+FFEF） */
function hasCjkOrFullWidth(s: string): boolean {
  for (let i = 0; i < s.length; i++) {
    const c: number = s.charCodeAt(i);
    if ((c >= 0x4e00 && c <= 0x9fff) || (c >= 0xff00 && c <= 0xffef)) {
      return true;
    }
  }
  return false;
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

    it('l10n_keys_constants_have_en_and_ja_entries', 0, () => {
      // 动态调用点引用的 L10nKeys 常量：每一条在 EN / JA 表里都必须有条目，缺任一条即失败
      const missing: string[] = [];
      for (let i = 0; i < L10N_KEY_CONSTANTS.length; i++) {
        const k: string = L10N_KEY_CONSTANTS[i];
        if (EN[k] === undefined) {
          missing.push('EN:' + k);
        }
        if (JA[k] === undefined) {
          missing.push('JA:' + k);
        }
      }
      expect(L10N_KEY_CONSTANTS.length > 0).assertTrue();
      expect(missing.join(' / ')).assertEqual('');
    });

    it('l10n_key_constants_are_collected_without_duplicates', 0, () => {
      // L10N_KEY_CONSTANTS 由 tools/gen-l10n-used-keys.py 从 common/L10nKeys.ets 的
      // export const 声明自动生成，不再手工维护数组；这里校验无重复且都已进入 used-keys。
      const seen: Record<string, boolean> = {};
      const missingFromUsed: string[] = [];
      for (let i = 0; i < L10N_KEY_CONSTANTS.length; i++) {
        const k: string = L10N_KEY_CONSTANTS[i];
        expect(seen[k] === undefined).assertTrue();
        seen[k] = true;
        if (L10N_USED_KEYS.indexOf(k) < 0) {
          missingFromUsed.push(k);
        }
      }
      expect(L10N_KEY_CONSTANTS.length > 10).assertTrue();
      expect(missingFromUsed.join(' / ')).assertEqual('');
    });

    it('orphan_keys_are_removed_from_both_tables', 0, () => {
      // 7 个只在表里出现、src/main 无引用的孤儿 key 已从 EN / JA 两张表删除，
      // 恢复「表 = 实际用到的 key」不变式。
      const orphans: string[] = [
        '保存档案', '自动切换内外网', '已关闭自动切换，使用上次选择的地址',
        '当前生效地址', '重新测速并选路', '暂无数据', '没有标签'
      ];
      for (let i = 0; i < orphans.length; i++) {
        expect(EN[orphans[i]] === undefined).assertTrue();
        expect(JA[orphans[i]] === undefined).assertTrue();
      }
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

      // 新增整句模板同样检查：不能出现全角标点混排，括号必须成对
      const submitted: string = TextTemplate.fill(EN['已提交（#{0}），等待完成…'], ['123']);
      expect(submitted).assertEqual('Submitted (#123), waiting…');
      expect(hasFullWidthPunct(submitted)).assertFalse();
      expect(submitted.split('(').length - 1).assertEqual(1);
      expect(submitted.split(')').length - 1).assertEqual(1);
      const recent: string = TextTemplate.fill(EN['最近失败：{0}'], ['boom']);
      expect(recent).assertEqual('Last failure: boom');
      expect(hasFullWidthPunct(recent)).assertFalse();
      const saved: string = TextTemplate.fill(EN['已保存「{0}」'], ['mine']);
      expect(saved).assertEqual('Saved "mine"');
      expect(hasFullWidthPunct(saved)).assertFalse();
      const errDetail: string = TextTemplate.fill(EN['{0}：{1}'], ['Transport error', 'boom']);
      expect(errDetail).assertEqual('Transport error: boom');
      expect(hasFullWidthPunct(errDetail)).assertFalse();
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

      // 新增整句模板：日文全角括号 / 冒号，同样不能混排
      const submitted: string = TextTemplate.fill(JA['已提交（#{0}），等待完成…'], ['123']);
      expect(submitted).assertEqual('送信済み（#123）、完了待ち…');
      expect(hasAsciiPunct(submitted.replace('#', ''))).assertFalse();
      expect(submitted.split('（').length - 1).assertEqual(1);
      expect(submitted.split('）').length - 1).assertEqual(1);
      const recent: string = TextTemplate.fill(JA['最近失败：{0}'], ['boom']);
      expect(recent).assertEqual('直近の失敗：boom');
      expect(hasAsciiPunct(recent)).assertFalse();
      expect(recent.split('：').length - 1).assertEqual(1);
      const saved: string = TextTemplate.fill(JA['已保存「{0}」'], ['mine']);
      expect(saved).assertEqual('保存しました「mine」');
      expect(hasAsciiPunct(saved)).assertFalse();
      const errDetail: string = TextTemplate.fill(JA['{0}：{1}'], ['通信エラー', 'boom']);
      expect(errDetail).assertEqual('通信エラー：boom');
      expect(hasAsciiPunct(errDetail)).assertFalse();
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

    it('dead_keys_are_removed_from_both_tables', 0, () => {
      const dead: string[] = [
        '等待完成…', '保存失败', '导出所选', '搜索失败', '最近失败',
        '服务端', '操作', '次数', '版本', '诊断', '次'
      ];
      for (let i = 0; i < dead.length; i++) {
        expect(EN[dead[i]] === undefined).assertTrue();
        expect(JA[dead[i]] === undefined).assertTrue();
      }
    });

    it('round71_templates_pair_punctuation_in_both_languages', 0, () => {
      const enRate: string = TextTemplate.fill(EN['成功率 {0}%'], ['99.5']);
      expect(enRate).assertEqual('Success rate 99.5%');
      expect(hasFullWidthPunct(enRate)).assertFalse();
      const enMs: string = TextTemplate.fill(EN['平均/最大 {0} / {1} ms'], ['12', '34']);
      expect(enMs).assertEqual('Avg / Max 12 / 34 ms');
      expect(hasFullWidthPunct(enMs)).assertFalse();
      const jaRate: string = TextTemplate.fill(JA['成功率 {0}%'], ['99.5']);
      expect(jaRate).assertEqual('成功率 99.5%');
      const jaMs: string = TextTemplate.fill(JA['平均/最大 {0} / {1} ms'], ['12', '34']);
      expect(jaMs).assertEqual('平均/最大 12 / 34 ms');

      const enSwitch: string = TextTemplate.fill(EN['已切换到「{0}」'], ['home']);
      expect(enSwitch).assertEqual('Switched to "home"');
      expect(hasFullWidthPunct(enSwitch)).assertFalse();
      expect(enSwitch.split('"').length - 1).assertEqual(2);
      const jaSwitch: string = TextTemplate.fill(JA['已切换到「{0}」'], ['home']);
      expect(jaSwitch).assertEqual('「home」に切り替えました');
      expect(jaSwitch.split('「').length - 1).assertEqual(1);
      expect(jaSwitch.split('」').length - 1).assertEqual(1);
      const enRename: string = TextTemplate.fill(EN['已改名为「{0}」'], ['new']);
      expect(enRename).assertEqual('Renamed to "new"');
      expect(hasFullWidthPunct(enRename)).assertFalse();
      const enDelete: string = TextTemplate.fill(EN['已删除「{0}」'], ['old']);
      expect(enDelete).assertEqual('Deleted "old"');
      expect(hasFullWidthPunct(enDelete)).assertFalse();

      const enBatch: string = TextTemplate.fill(EN['批量编辑（{0} 项）'], ['3']);
      expect(enBatch).assertEqual('Batch edit (3 items)');
      expect(hasFullWidthPunct(enBatch)).assertFalse();
      expect(enBatch.split('(').length - 1).assertEqual(1);
      expect(enBatch.split(')').length - 1).assertEqual(1);
      const jaBatch: string = TextTemplate.fill(JA['批量编辑（{0} 项）'], ['3']);
      expect(jaBatch).assertEqual('一括編集（3 件）');
      expect(jaBatch.split('（').length - 1).assertEqual(1);
      expect(jaBatch.split('）').length - 1).assertEqual(1);
    });

    it('round72_sort_labels_are_translated_in_both_tables', 0, () => {
      // 排序标签（SortOption.label）在 EN / JA 两表里都必须有条目
      const labels: string[] = [
        '名称', '添加时间', '短片数', '评分', '日期', '收藏时间', '最新', '标题', '时长'
      ];
      for (let i = 0; i < labels.length; i++) {
        expect(EN[labels[i]] === undefined).assertFalse();
        expect(JA[labels[i]] === undefined).assertFalse();
      }
      expect(EN['名称']).assertEqual('Name');
      expect(JA['收藏时间']).assertEqual('お気に入り日時');
    });

    it('round72_scan_and_batch_prompts_pair_punctuation', 0, () => {
      // 本轮新增的批量编辑 / 选择面板 / 扫描提示：两表齐全，英文不得混入全角标点
      const keys: string[] = [
        '标记已整理', '标记未整理', '未选择改动', '将应用到选中项',
        '没有可选项', '（无名）', '提交失败', '已提交，可在任务队列查看进度',
        '已提交，结果见任务队列', '全量重扫已提交', '增量扫描已提交', '预演清理已提交', '清理已提交'
      ];
      for (let i = 0; i < keys.length; i++) {
        expect(EN[keys[i]] === undefined).assertFalse();
        expect(JA[keys[i]] === undefined).assertFalse();
      }
      const enSel: string = TextTemplate.fill(EN['选择性扫描 {0} 个目录 已提交'], ['3']);
      expect(enSel).assertEqual('Selective scan of 3 folders submitted');
      expect(hasFullWidthPunct(enSel)).assertFalse();
      const jaSel: string = TextTemplate.fill(JA['选择性扫描 {0} 个目录 已提交'], ['3']);
      expect(jaSel).assertEqual('選択スキャン 3 個のフォルダを送信しました');
      expect(hasAsciiPunct(jaSel)).assertFalse();
      expect(hasFullWidthPunct(EN['已提交，可在任务队列查看进度'])).assertFalse();
      expect(EN['已提交，可在任务队列查看进度'].split(';').length - 1).assertEqual(1);
      expect(hasFullWidthPunct(EN['（无名）'])).assertFalse();
      expect(EN['（无名）'].split('(').length - 1).assertEqual(1);
      expect(EN['（无名）'].split(')').length - 1).assertEqual(1);
    });

    it('round73_sort_direction_and_rating_labels_are_localized', 0, () => {
      const keys: string[] = [
        '↓ 降序', '↑ 升序', '未评分', '{0} 星', '{0} 星（{1}/100）'
      ];
      for (let i = 0; i < keys.length; i++) {
        expect(EN[keys[i]] === undefined).assertFalse();
        expect(JA[keys[i]] === undefined).assertFalse();
        expect(hasCjkOrFullWidth(EN[keys[i]])).assertFalse();
      }
      expect(EN['↓ 降序']).assertEqual('↓ Descending');
      expect(EN['↑ 升序']).assertEqual('↑ Ascending');
      expect(EN['未评分']).assertEqual('Not rated');
      expect(JA['↓ 降序']).assertEqual('↓ 降順');
      expect(JA['未评分']).assertEqual('未評価');
      const enStar: string = TextTemplate.fill(EN['{0} 星'], ['4.5']);
      expect(enStar).assertEqual('4.5 stars');
      expect(hasCjkOrFullWidth(enStar)).assertFalse();
      const enRating: string = TextTemplate.fill(EN['{0} 星（{1}/100）'], ['4.5', '90']);
      expect(enRating).assertEqual('4.5 stars (90/100)');
      expect(hasFullWidthPunct(enRating)).assertFalse();
      expect(enRating.split('(').length - 1).assertEqual(1);
      expect(enRating.split(')').length - 1).assertEqual(1);
      const jaRating: string = TextTemplate.fill(JA['{0} 星（{1}/100）'], ['4.5', '90']);
      expect(jaRating).assertEqual('4.5 スター（90/100）');
      expect(hasAsciiPunct(jaRating)).assertFalse();
      expect(jaRating.split('（').length - 1).assertEqual(1);
      expect(jaRating.split('）').length - 1).assertEqual(1);
    });
  });
}
