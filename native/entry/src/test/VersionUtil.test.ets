import { describe, it, expect } from '@ohos/hypium';
import { VersionUtil } from '../main/ets/common/VersionUtil';

export default function versionUtilTest() {
  describe('VersionUtil', () => {
    it('compare_ignores_v_prefix_and_case', 0, () => {
      expect(VersionUtil.compareVersions('v1.2.3', '1.2.3')).assertEqual(0);
      expect(VersionUtil.compareVersions('V1.2.3', 'v1.2.3')).assertEqual(0);
      expect(VersionUtil.compareVersions('v1.2.4', '1.2.3')).assertEqual(1);
    });

    it('compare_missing_segments_as_zero', 0, () => {
      expect(VersionUtil.compareVersions('1.2', '1.2.0')).assertEqual(0);
      expect(VersionUtil.compareVersions('1.2.0.0', '1.2')).assertEqual(0);
      expect(VersionUtil.compareVersions('1.2.1', '1.2')).assertEqual(1);
    });

    it('compare_prerelease_suffix_treated_as_same_by_known_tradeoff', 0, () => {
      expect(VersionUtil.compareVersions('1.0.3-beta', '1.0.3')).assertEqual(0);
      expect(VersionUtil.compareVersions('1.0.3', '1.0.3-beta')).assertEqual(0);
    });

    it('compare_multi_digit_numeric_segments', 0, () => {
      expect(VersionUtil.compareVersions('1.10.0', '1.9.9')).assertEqual(1);
      expect(VersionUtil.compareVersions('1.9.9', '1.10.0')).assertEqual(-1);
      expect(VersionUtil.compareVersions('33858911', '1.0.1')).assertEqual(1);
    });

    it('compare_extra_segments', 0, () => {
      expect(VersionUtil.compareVersions('1.2.3.4', '1.2.3')).assertEqual(1);
      expect(VersionUtil.compareVersions('1.2.3', '1.2.3.4')).assertEqual(-1);
    });

    it('versionParts_handles_empty_and_non_numeric', 0, () => {
      expect(VersionUtil.leadingNumber('2-beta')).assertEqual(2);
      expect(VersionUtil.leadingNumber('beta')).assertEqual(0);
      expect(VersionUtil.versionParts('v1.2.3').length).assertEqual(3);
      expect(VersionUtil.versionParts('v1.2.3')[0]).assertEqual(1);
      expect(VersionUtil.compareVersions('1.x.3', '1.0.3')).assertEqual(0);
    });

    it('versionLabel_adds_v_once', 0, () => {
      expect(VersionUtil.versionLabel('1.2.3')).assertEqual('v1.2.3');
      expect(VersionUtil.versionLabel('v1.2.3')).assertEqual('v1.2.3');
      expect(VersionUtil.versionLabel('V1.2.3')).assertEqual('V1.2.3');
      expect(VersionUtil.versionLabel(' 2.0 ')).assertEqual('v2.0');
    });
  });
}
