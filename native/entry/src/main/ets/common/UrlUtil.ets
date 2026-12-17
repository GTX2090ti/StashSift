/**
 * StashSift — URL 工具（纯函数，便于单测）
 */

export class UrlUtil {
  /**
   * 归一化索引源 / 包来源 URL，用于比较两个来源是否相同：
   * - 去首尾空白
   * - 去掉尾部斜杠
   * - scheme 与 host 转小写
   * - http 与 https 视为**不同**来源（保守，避免把包误判成来自另一台服务器）
   * - 路径大小写保持原样（路径可能区分大小写）
   */
  static normalizeSourceUrl(raw: string | undefined | null): string {
    if (raw === undefined || raw === null) {
      return ''
    }
    let s: string = raw.trim()
    if (s.length === 0) {
      return ''
    }
    let scheme: string = ''
    let rest: string = s
    const schemeIdx: number = s.indexOf('://')
    if (schemeIdx >= 0) {
      scheme = s.substring(0, schemeIdx).toLowerCase()
      rest = s.substring(schemeIdx + 3)
    }
    // 去掉尾部斜杠（保留 "scheme://" 本身不被误删）
    while (rest.endsWith('/') && rest.length > 1) {
      rest = rest.substring(0, rest.length - 1)
    }
    if (rest === '/') {
      rest = ''
    }
    const slash: number = rest.indexOf('/')
    const hostRaw: string = slash >= 0 ? rest.substring(0, slash) : rest
    const path: string = slash >= 0 ? rest.substring(slash) : ''
    const host: string = hostRaw.toLowerCase()
    return scheme.length > 0 ? scheme + '://' + host + path : host + path
  }

  /** 取来源 URL 的主机名（小写，不含协议与路径）；无效输入返回空串 */
  static sourceHost(raw: string | undefined | null): string {
    if (raw === undefined || raw === null) {
      return ''
    }
    const s: string = raw.trim()
    if (s.length === 0) {
      return ''
    }
    const schemeIdx: number = s.indexOf('://')
    const rest: string = schemeIdx >= 0 ? s.substring(schemeIdx + 3) : s
    const slash: number = rest.indexOf('/')
    const host: string = slash >= 0 ? rest.substring(0, slash) : rest
    return host.toLowerCase()
  }
}
