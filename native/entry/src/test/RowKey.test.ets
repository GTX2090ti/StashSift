import { describe, it, expect } from '@ohos/hypium';
import { PackageDto } from '../main/ets/models/Models';
import { RowKeyTable } from '../main/ets/common/RowKeyTable';
import { ScraperIndex } from '../main/ets/common/ScraperIndex';
import { UrlUtil } from '../main/ets/common/UrlUtil';

const COMMUNITY_INDEX: string = 'https://stashapp.github.io/CommunityScrapers/stable/index.yml';

function pkg(id: string, version: string, source?: string): PackageDto {
  const p: PackageDto = { package_id: id, name: id, version: version };
  if (source !== undefined) {
    p.sourceURL = source;
  }
  return p;
}

/** 页面里 rowKeyBase 的等价实现：id + 归一化来源 + 版本 + state */
function baseOf(p: PackageDto, state: string): string {
  return RowKeyTable.base(
    (p.package_id === undefined ? '' : p.package_id),
    UrlUtil.normalizeSourceUrl(p.sourceURL),
    (p.version === undefined ? '' : p.version),
    state
  );
}

function buildTable(rows: PackageDto[], states: string[]): RowKeyTable {
  const bases: string[] = [];
  for (let i = 0; i < rows.length; i++) {
    bases.push(baseOf(rows[i], states[i]));
  }
  const t: RowKeyTable = new RowKeyTable();
  t.build(rows, bases);
  return t;
}

function allKeys(t: RowKeyTable, n: number): string[] {
  const out: string[] = [];
  for (let i = 0; i < n; i++) {
    out.push(t.keyAt(i));
  }
  return out;
}

export default function rowKeyTest() {
  describe('RowKeyTable', () => {
    it('keys_are_unique_and_indexed_in_order', 0, () => {
      const rows: PackageDto[] = [
        pkg('avbase', '1.0.0', COMMUNITY_INDEX),
        pkg('foo', '2.0.0', COMMUNITY_INDEX)
      ];
      const t: RowKeyTable = buildTable(rows, ['', '']);
      const keys: string[] = allKeys(t, rows.length);
      expect(keys.length).assertEqual(2);
      expect(keys[0] === keys[1]).assertFalse();
      expect(t.keyAt(0)).assertEqual(baseOf(rows[0], ''));
      expect(t.keyAt(1)).assertEqual(baseOf(rows[1], ''));
    });

    it('duplicate_rows_still_get_unique_keys', 0, () => {
      // 完全相同的三项（id + 来源 + 版本 + state 都一样）：key 仍必须唯一，否则 ForEach 会合并行
      const a: PackageDto = pkg('avbase', '1.0.0', COMMUNITY_INDEX);
      const b: PackageDto = pkg('avbase', '1.0.0', COMMUNITY_INDEX);
      const c: PackageDto = pkg('avbase', '1.0.0', COMMUNITY_INDEX);
      const rows: PackageDto[] = [a, b, c];
      const t: RowKeyTable = buildTable(rows, ['', '', '']);
      const keys: string[] = allKeys(t, rows.length);
      expect(keys[0]).assertEqual(baseOf(a, ''));
      expect(keys[1]).assertEqual(baseOf(a, '') + '|#1');
      expect(keys[2]).assertEqual(baseOf(a, '') + '|#2');
      expect(keys[0] === keys[1]).assertFalse();
      expect(keys[1] === keys[2]).assertFalse();
      expect(keys[0] === keys[2]).assertFalse();
      // 按对象查表与按下标取到的是同一个 key
      expect(t.keyOf(a)).assertEqual(keys[0]);
      expect(t.keyOf(b)).assertEqual(keys[1]);
      expect(t.keyOf(c)).assertEqual(keys[2]);
    });

    it('reorder_keeps_key_of_each_row', 0, () => {
      // 重排后同一行（对象相同）的 key 不能互换：旧实现把序号拼在末尾且按可见顺序算，
      // 列表一变整批 key 就会错位，行被当成新行重建。
      const a: PackageDto = pkg('avbase', '1.0.0', COMMUNITY_INDEX);
      const b: PackageDto = pkg('foo', '2.0.0', COMMUNITY_INDEX);
      const c: PackageDto = pkg('bar', '3.0.0', COMMUNITY_INDEX);
      const forward: PackageDto[] = [a, b, c];
      const reversed: PackageDto[] = [c, b, a];
      const tf: RowKeyTable = buildTable(forward, ['', '', '']);
      const tr: RowKeyTable = buildTable(reversed, ['', '', '']);
      expect(tr.keyOf(a)).assertEqual(tf.keyOf(a));
      expect(tr.keyOf(b)).assertEqual(tf.keyOf(b));
      expect(tr.keyOf(c)).assertEqual(tf.keyOf(c));
      expect(tr.keyAt(0)).assertEqual(tf.keyAt(2));
      expect(tr.keyAt(2)).assertEqual(tf.keyAt(0));
    });

    it('search_filter_does_not_change_keys', 0, () => {
      // 搜索只缩小可见集合：留下行的 key 与过滤前一致（不会因为下标变化而重建）
      const a: PackageDto = pkg('avbase', '1.0.0', COMMUNITY_INDEX);
      const b: PackageDto = pkg('foo', '2.0.0', COMMUNITY_INDEX);
      const c: PackageDto = pkg('bar', '3.0.0', COMMUNITY_INDEX);
      const full: RowKeyTable = buildTable([a, b, c], ['', '', '']);
      const filtered: RowKeyTable = buildTable([b, c], ['', '', '']);
      expect(filtered.keyOf(b)).assertEqual(full.keyOf(b));
      expect(filtered.keyOf(c)).assertEqual(full.keyOf(c));
    });

    it('state_flip_changes_key_so_row_rebuilds', 0, () => {
      // 版本 / 状态翻转必须换 key，否则「更新到」按钮会停留在陈旧渲染
      const p: PackageDto = pkg('avbase', '1.0.0', COMMUNITY_INDEX);
      const before: RowKeyTable = buildTable([p], ['']);
      const after: RowKeyTable = buildTable([p], ['1.1.0']);
      expect(before.keyOf(p) === after.keyOf(p)).assertFalse();
      expect(after.keyOf(p).indexOf('1.1.0') >= 0).assertTrue();

      // 版本自身变化同样换 key
      const q: PackageDto = pkg('avbase', '1.0.1', COMMUNITY_INDEX);
      const upgraded: RowKeyTable = buildTable([q], ['']);
      expect(upgraded.keyOf(q) === before.keyOf(p)).assertFalse();
    });

    it('index_state_is_used_as_key_state', 0, () => {
      // 与页面一致：state 取自 ScraperIndex 查表（不在 key 里重算版本）
      const inst: PackageDto[] = [pkg('avbase', '1.0.0', COMMUNITY_INDEX)];
      const avail: PackageDto[] = [pkg('avbase', '1.1.0', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      const state: string = idx.updateVersionForInstalled(inst[0]);
      expect(state).assertEqual('1.1.0');
      const t: RowKeyTable = buildTable(inst, [state]);
      expect(t.keyAt(0).indexOf('|1.1.0') >= 0).assertTrue();

      // 索引更新后（无更新）state 变空 → key 变
      const idx2: ScraperIndex = new ScraperIndex(inst, [], COMMUNITY_INDEX);
      const t2: RowKeyTable = buildTable(inst, [idx2.updateVersionForInstalled(inst[0])]);
      expect(t2.keyAt(0) === t.keyAt(0)).assertFalse();
    });

    it('key_lookup_is_constant_time_for_any_index', 0, () => {
      // 120 行（MAX_ROWS）时按下标取 key 仍是单次数组访问：这里只验证越界安全与规模无关
      const rows: PackageDto[] = [];
      for (let i = 0; i < 120; i++) {
        rows.push(pkg('p' + i.toString(), '1.0.' + i.toString(), COMMUNITY_INDEX));
      }
      const states: string[] = [];
      for (let i = 0; i < 120; i++) {
        states.push('');
      }
      const t: RowKeyTable = buildTable(rows, states);
      expect(t.size()).assertEqual(120);
      expect(t.keyAt(0).length > 0).assertTrue();
      expect(t.keyAt(119).length > 0).assertTrue();
      expect(t.keyAt(0) === t.keyAt(119)).assertFalse();
      expect(t.keyAt(-1)).assertEqual('');
      expect(t.keyAt(120)).assertEqual('');
    });

    it('missing_row_returns_empty_key_instead_of_throwing', 0, () => {
      const t: RowKeyTable = new RowKeyTable();
      t.build([], []);
      expect(t.keyOf(pkg('ghost', '1.0.0'))).assertEqual('');
      expect(t.keyAt(0)).assertEqual('');
    });

    it('rebuild_clears_stale_row_keys_from_previous_build', 0, () => {
      // 连续 build 两次（新一轮 rows 是新数组）：上一轮的 PackageDto 映射不能残留在 byRow
      const oldRows: PackageDto[] = [pkg('old', '1.0.0', COMMUNITY_INDEX)];
      const newRows: PackageDto[] = [pkg('new', '2.0.0', COMMUNITY_INDEX)];
      const t: RowKeyTable = new RowKeyTable();
      t.build(oldRows, [baseOf(oldRows[0], '')]);
      expect(t.keyOf(oldRows[0]).length > 0).assertTrue();
      t.build(newRows, [baseOf(newRows[0], '')]);
      expect(t.size()).assertEqual(1);
      expect(t.keyOf(oldRows[0])).assertEqual('');
      expect(t.keyOf(newRows[0]).length > 0).assertTrue();
      expect(t.keyAt(0)).assertEqual(baseOf(newRows[0], ''));
    });
  });
}
