/**
 * StashSift — 版本号比较纯函数
 *
 * 已知取舍（评审 #11）：预发布版与正式版视为相等（1.0.3-beta == 1.0.3），
 * 因此不会仅因预发布后缀不同而提示更新；纯数字版本按数值大小比较。
 */

export class VersionUtil {
  /**
   * 版本比较：>0 表示 a 更新，<0 表示 b 更新，0 相等。
   * 去开头的 v/V 前缀，按 . 分段，每段取开头的连续数字，缺段按 0（1.2 == 1.2.0）。
   */
  static compareVersions(a: string, b: string): number {
    const pa: number[] = VersionUtil.versionParts(a)
    const pb: number[] = VersionUtil.versionParts(b)
    const n: number = pa.length > pb.length ? pa.length : pb.length
    for (let i = 0; i < n; i++) {
      const x: number = i < pa.length ? pa[i] : 0
      const y: number = i < pb.length ? pb[i] : 0
      if (x !== y) {
        return x > y ? 1 : -1
      }
    }
    return 0
  }

  /** 版本分段：去 v/V 前缀，按 . 分段，每段取开头的连续数字（整段无数字按 0） */
  static versionParts(v: string): number[] {
    let s: string = v === undefined || v === null ? '' : v.trim()
    if (s.length > 0 && (s.charAt(0) === 'v' || s.charAt(0) === 'V')) {
      s = s.substring(1)
    }
    const segs: string[] = s.split('.')
    const out: number[] = []
    for (let i = 0; i < segs.length; i++) {
      out.push(VersionUtil.leadingNumber(segs[i]))
    }
    return out
  }

  /** 取一段开头的连续数字（2-beta -> 2），整段无数字按 0 */
  static leadingNumber(seg: string): number {
    let digits: string = ''
    for (let i = 0; i < seg.length; i++) {
      const c: string = seg.charAt(i)
      if (c < '0' || c > '9') {
        break
      }
      digits = digits + c
    }
    return digits.length > 0 ? Number.parseInt(digits) : 0
  }

  /** 显示用版本号：统一带 v 前缀（原本就有 v/V 就不重复加） */
  static versionLabel(v: string): string {
    const s: string = v === undefined || v === null ? '' : v.trim()
    if (s.length > 0 && (s.charAt(0) === 'v' || s.charAt(0) === 'V')) {
      return s
    }
    return 'v' + s
  }
}
