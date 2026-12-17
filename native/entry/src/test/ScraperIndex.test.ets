import { describe, it, expect } from '@ohos/hypium';
import { PackageDto } from '../main/ets/models/Models';
import {
  ScraperIndex,
  INSTALLED_STATE_NONE,
  INSTALLED_STATE_SAME,
  INSTALLED_STATE_OTHER_SOURCE,
  UNKNOWN_SOURCE_UPDATE_HINT
} from '../main/ets/common/ScraperIndex';
import { VersionUtil } from '../main/ets/common/VersionUtil';

const GTX_INDEX: string = 'http://192.168.2.180:9999/index.yml';
const COMMUNITY_INDEX: string = 'https://stashapp.github.io/CommunityScrapers/stable/index.yml';

function pkg(id: string, version: string, source?: string): PackageDto {
  const p: PackageDto = { package_id: id, name: id, version: version };
  if (source !== undefined) {
    p.sourceURL = source;
  }
  return p;
}

export default function scraperIndexTest() {
  describe('ScraperIndex', () => {
    it('numeric_version_trap_33858911_is_numerically_greater', 0, () => {
      // 固定这个数值陷阱：跨索引兜底一旦触发就会显示「更新到 v33858911」并装出第三个包
      expect(VersionUtil.compareVersions('33858911', '1.0.1')).assertEqual(1);
    });

    it('same_index_normalized_source_matches_update', 0, () => {
      const inst: PackageDto[] = [pkg('avbase', '1.0.1', 'https://StashApp.GitHub.io/CommunityScrapers/stable/index.yml/')];
      const avail: PackageDto[] = [pkg('avbase', '1.0.2', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      expect(idx.hasUpdate(inst[0])).assertTrue();
      expect(idx.updateVersionForInstalled(inst[0])).assertEqual('1.0.2');
      expect(idx.installedStateForAvailable(avail[0])).assertEqual(INSTALLED_STATE_SAME);
      expect(idx.hasUncertainSource()).assertFalse();
      expect(idx.updateBlockedReasonForInstalled(inst[0])).assertEqual('');
      expect(idx.updateSourceFor(inst[0], COMMUNITY_INDEX)).assertEqual(COMMUNITY_INDEX);
    });

    it('same_index_lower_or_equal_version_no_update', 0, () => {
      const inst: PackageDto[] = [pkg('foo', '1.2.0', COMMUNITY_INDEX)];
      const avail: PackageDto[] = [pkg('foo', '1.2', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      expect(idx.hasUpdate(inst[0])).assertFalse();
      expect(idx.updateVersionForInstalled(inst[0])).assertEqual('');
    });

    it('cross_index_same_id_never_falls_back_by_id', 0, () => {
      // 真实数据形状：installed 的 avbase 来自 GTX 索引 v1.0.1，available 只有 community 索引 v33858911
      const inst: PackageDto[] = [pkg('avbase', '1.0.1', GTX_INDEX)];
      const avail: PackageDto[] = [pkg('avbase', '33858911', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      expect(idx.hasUpdate(inst[0])).assertFalse();
      expect(idx.updateVersionForInstalled(inst[0])).assertEqual('');
      expect(idx.installedStateForAvailable(avail[0])).assertEqual(INSTALLED_STATE_OTHER_SOURCE);
      expect(idx.updateSourceFor(inst[0], COMMUNITY_INDEX)).assertEqual(GTX_INDEX);
      expect(idx.updateBlockedReasonForInstalled(inst[0])).assertEqual('');
      expect(idx.hasUncertainSource()).assertFalse();
    });

    it('http_and_https_are_different_sources', 0, () => {
      const inst: PackageDto[] = [pkg('foo', '1.0.0', 'http://example.com/index.yml')];
      const avail: PackageDto[] = [pkg('foo', '2.0.0', 'https://example.com/index.yml')];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, 'https://example.com/index.yml');
      expect(idx.hasUpdate(inst[0])).assertFalse();
      expect(idx.installedStateForAvailable(avail[0])).assertEqual(INSTALLED_STATE_OTHER_SOURCE);
    });

    it('missing_installed_source_never_updates_and_shows_explicit_hint', 0, () => {
      // 旧服务端 installed 无 sourceURL：即使 available 中同 id 唯一，也不跨索引猜测更新
      const inst: PackageDto[] = [pkg('avbase', '1.0.1')];
      const avail: PackageDto[] = [pkg('avbase', '33858911', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      expect(idx.hasUpdate(inst[0])).assertFalse();
      expect(idx.updateVersionForInstalled(inst[0])).assertEqual('');
      expect(idx.hasUncertainSource()).assertTrue();
      expect(idx.updateBlockedReasonForInstalled(inst[0])).assertEqual(UNKNOWN_SOURCE_UPDATE_HINT);
      expect(UNKNOWN_SOURCE_UPDATE_HINT).assertEqual('来源未知，无法判断更新');
      // tab0 已安装判定仍按 id 命中（来源未知按已安装保守处理，避免重复装包）
      expect(idx.installedStateForAvailable(avail[0])).assertEqual(INSTALLED_STATE_SAME);
      // 更新地址兜底：无 matched、无自身 sourceURL → 当前索引地址
      expect(idx.updateSourceFor(inst[0], COMMUNITY_INDEX)).assertEqual(COMMUNITY_INDEX);
    });

    it('missing_installed_source_with_multiple_same_id_still_no_update', 0, () => {
      const inst: PackageDto[] = [pkg('avbase', '1.0.1')];
      const avail: PackageDto[] = [
        pkg('avbase', '33858911', COMMUNITY_INDEX),
        pkg('avbase', '2.0.0', GTX_INDEX)
      ];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      expect(idx.hasUpdate(inst[0])).assertFalse();
      expect(idx.hasUncertainSource()).assertTrue();
      expect(idx.updateBlockedReasonForInstalled(inst[0])).assertEqual(UNKNOWN_SOURCE_UPDATE_HINT);
    });

    it('not_installed_is_none', 0, () => {
      const avail: PackageDto[] = [pkg('newpkg', '1.0.0', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex([], avail, COMMUNITY_INDEX);
      expect(idx.installedStateForAvailable(avail[0])).assertEqual(INSTALLED_STATE_NONE);
      expect(idx.hasUncertainSource()).assertFalse();
    });

    it('duplicate_installed_same_id_distinguished_by_source', 0, () => {
      const inst: PackageDto[] = [
        pkg('avbase', '1.0.1', GTX_INDEX),
        pkg('avbase', '1.0.0', COMMUNITY_INDEX)
      ];
      const avail: PackageDto[] = [pkg('avbase', '1.0.2', COMMUNITY_INDEX)];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      // 只有 community 来源那条有更新，GTX 那条不能借 community 的版本更新
      expect(idx.hasUpdate(inst[0])).assertFalse();
      expect(idx.updateVersionForInstalled(inst[0])).assertEqual('');
      expect(idx.hasUpdate(inst[1])).assertTrue();
      expect(idx.updateVersionForInstalled(inst[1])).assertEqual('1.0.2');
      expect(idx.updateSourceFor(inst[0], COMMUNITY_INDEX)).assertEqual(GTX_INDEX);
      expect(idx.updateSourceFor(inst[1], COMMUNITY_INDEX)).assertEqual(COMMUNITY_INDEX);
    });

    it('update_source_priority_matched_then_own_then_current', 0, () => {
      // matched：返回 available 那条的 sourceURL（即使写法大小写/尾斜杠不同）
      const inst1: PackageDto[] = [pkg('foo', '1.0.0', 'http://Example.com/index.yml/')];
      const avail1: PackageDto[] = [pkg('foo', '1.1.0', 'http://example.com/index.yml')];
      const idx1: ScraperIndex = new ScraperIndex(inst1, avail1, 'http://current/index.yml');
      expect(idx1.updateSourceFor(inst1[0], 'http://current/index.yml')).assertEqual('http://example.com/index.yml');

      // 找不到同源 → 退回已装包自己的 sourceURL
      const inst2: PackageDto[] = [pkg('foo', '1.0.0', GTX_INDEX)];
      const idx2: ScraperIndex = new ScraperIndex(inst2, [], 'http://current/index.yml');
      expect(idx2.updateSourceFor(inst2[0], 'http://current/index.yml')).assertEqual(GTX_INDEX);

      // 都没有 → 当前索引地址（trim）
      const inst3: PackageDto[] = [pkg('foo', '1.0.0')];
      const idx3: ScraperIndex = new ScraperIndex(inst3, [], 'http://current/index.yml');
      expect(idx3.updateSourceFor(inst3[0], '  http://current/index.yml  ')).assertEqual('http://current/index.yml');
    });

    it('available_missing_source_uses_current_index_source', 0, () => {
      const inst: PackageDto[] = [pkg('foo', '1.0.0', COMMUNITY_INDEX)];
      const avail: PackageDto[] = [pkg('foo', '1.1.0')];
      const idx: ScraperIndex = new ScraperIndex(inst, avail, COMMUNITY_INDEX);
      expect(idx.hasUpdate(inst[0])).assertTrue();
      expect(idx.installedStateForAvailable(avail[0])).assertEqual(INSTALLED_STATE_SAME);
    });
  });
}
