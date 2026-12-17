import { describe, it, expect } from '@ohos/hypium';
import { UrlUtil } from '../main/ets/common/UrlUtil';

export default function urlUtilTest() {
  describe('UrlUtil', () => {
    it('normalize_trims_and_strips_trailing_slash', 0, () => {
      expect(UrlUtil.normalizeSourceUrl('  https://example.com/index.yml/  '))
        .assertEqual('https://example.com/index.yml');
      expect(UrlUtil.normalizeSourceUrl('https://example.com/index.yml///'))
        .assertEqual('https://example.com/index.yml');
      expect(UrlUtil.normalizeSourceUrl('https://example.com/'))
        .assertEqual('https://example.com');
    });

    it('normalize_lowercases_host_and_scheme_keeps_path_case', 0, () => {
      expect(UrlUtil.normalizeSourceUrl('HTTPS://StashApp.GitHub.IO/CommunityScrapers/stable/index.yml'))
        .assertEqual('https://stashapp.github.io/CommunityScrapers/stable/index.yml');
      expect(UrlUtil.normalizeSourceUrl('http://192.168.2.180:9999/Index.yml'))
        .assertEqual('http://192.168.2.180:9999/Index.yml');
    });

    it('normalize_empty_or_missing_returns_empty', 0, () => {
      expect(UrlUtil.normalizeSourceUrl('')).assertEqual('');
      expect(UrlUtil.normalizeSourceUrl('   ')).assertEqual('');
      expect(UrlUtil.normalizeSourceUrl(undefined)).assertEqual('');
      expect(UrlUtil.normalizeSourceUrl(null)).assertEqual('');
    });

    it('normalize_keeps_http_and_https_distinct', 0, () => {
      const a: string = UrlUtil.normalizeSourceUrl('http://example.com/index.yml');
      const b: string = UrlUtil.normalizeSourceUrl('https://example.com/index.yml');
      expect(a === b).assertFalse();
      expect(a).assertEqual('http://example.com/index.yml');
      expect(b).assertEqual('https://example.com/index.yml');
    });

    it('normalize_same_source_with_case_and_slash_differs_only_by_normalization', 0, () => {
      const a: string = UrlUtil.normalizeSourceUrl('http://EXAMPLE.com:9999/index.yml/');
      const b: string = UrlUtil.normalizeSourceUrl('http://example.COM:9999/index.yml');
      expect(a).assertEqual(b);
    });

    it('sourceHost_returns_lowercase_host_without_path', 0, () => {
      expect(UrlUtil.sourceHost('https://StashApp.GitHub.io/CommunityScrapers/stable/index.yml'))
        .assertEqual('stashapp.github.io');
      expect(UrlUtil.sourceHost('http://192.168.2.180:9999/index.yml'))
        .assertEqual('192.168.2.180:9999');
      expect(UrlUtil.sourceHost('')).assertEqual('');
      expect(UrlUtil.sourceHost(undefined)).assertEqual('');
    });
  });
}
