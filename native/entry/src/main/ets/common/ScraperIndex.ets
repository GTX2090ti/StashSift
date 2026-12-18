/**
 * StashSift — 刮削器包索引匹配（纯逻辑，便于单测）
 *
 * 规则：
 * - 来源比较用归一化后的 URL（UrlUtil.normalizeSourceUrl: trim / 去尾斜杠 / host 小写；http 与 https 不同）
 * - 已安装/可更新严格按 (id + 归一化来源) 匹配，绝不在来源不同的情况下按 id 兜底跨索引匹配
 * - 旧服务端 installed 没有 sourceURL（Stash<0.31）：来源无法确认，不显示更新按钮，
 *   该行给出「来源未知，无法判断更新」提示，页面状态行同步可见，不静默
 * - tab0 的「是否已安装」按 id 命中任一已装记录；命中但来源不同标为「其它来源」，不给安装按钮
 * - loadAll 后一次性建好 Map，渲染时 O(1) 查表，不再每行线性扫描
 */
import { PackageDto } from '../models/Models'
import { UrlUtil } from './UrlUtil'
import { VersionUtil } from './VersionUtil'
import { L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT } from './L10nKeys'

/** tab0 可安装行：未安装 */
export const INSTALLED_STATE_NONE: number = 0
/** tab0 可安装行：已安装（同来源或来源未知） */
export const INSTALLED_STATE_SAME: number = 1
/** tab0 可安装行：已安装，但来源不同（其它索引） */
export const INSTALLED_STATE_OTHER_SOURCE: number = 2
/** 已装包缺少 sourceURL（旧服务端）时，行内与页面状态行使用的明确提示（key 常量见 L10nKeys） */
export const UNKNOWN_SOURCE_UPDATE_HINT: string = L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT

export class ScraperIndex {
  private currentSource: string = ''
  private availableByKey: Map<string, PackageDto> = new Map<string, PackageDto>()
  private installedById: Map<string, PackageDto[]> = new Map<string, PackageDto[]>()
  private updateVersionByRow: Map<string, string> = new Map<string, string>()
  private updateSourceByRow: Map<string, string> = new Map<string, string>()
  private unknownSourceRows: Map<string, boolean> = new Map<string, boolean>()
  private uncertainSource: boolean = false

  constructor(installed: PackageDto[], available: PackageDto[], currentSource: string) {
    this.currentSource = currentSource === undefined || currentSource === null ? '' : currentSource.trim()
    this.build(installed === undefined || installed === null ? [] : installed,
      available === undefined || available === null ? [] : available)
  }

  static idOf(p: PackageDto): string {
    const pid: string = ScraperIndex.raw(p.package_id)
    if (pid.length > 0) {
      return pid
    }
    return ScraperIndex.raw(p.name)
  }

  static versionOf(p: PackageDto): string {
    return ScraperIndex.raw(p.version)
  }

  /** 包自己的 sourceURL（原样 trim，缺失为空串） */
  static ownSourceOf(p: PackageDto): string {
    return ScraperIndex.raw(p.sourceURL)
  }

  private static raw(v: Object | undefined | null): string {
    if (v === undefined || v === null) {
      return ''
    }
    return v.toString().trim()
  }

  /** 已安装行的查找键：id + 归一化来源 + 当前版本（同包多索引时区分） */
  static rowKey(p: PackageDto): string {
    const id: string = ScraperIndex.idOf(p)
    const src: string = UrlUtil.normalizeSourceUrl(ScraperIndex.ownSourceOf(p))
    return id + '\u0000' + src + '\u0000' + ScraperIndex.versionOf(p)
  }

  private static pairKey(id: string, normalizedSource: string): string {
    return id + '\u0000' + normalizedSource
  }

  /** 可安装包（来自当前索引）的有效来源：优先自身 sourceURL，缺失时用当前索引地址 */
  private availableNormSource(p: PackageDto): string {
    const own: string = UrlUtil.normalizeSourceUrl(ScraperIndex.ownSourceOf(p))
    if (own.length > 0) {
      return own
    }
    return UrlUtil.normalizeSourceUrl(this.currentSource)
  }

  private build(installed: PackageDto[], available: PackageDto[]): void {
    for (let i = 0; i < available.length; i++) {
      const p: PackageDto = available[i]
      const id: string = ScraperIndex.idOf(p)
      if (id.length === 0) {
        continue
      }
      const src: string = this.availableNormSource(p)
      const key: string = ScraperIndex.pairKey(id, src)
      if (!this.availableByKey.has(key)) {
        this.availableByKey.set(key, p)
      }
    }

    for (let i = 0; i < installed.length; i++) {
      const p: PackageDto = installed[i]
      const id: string = ScraperIndex.idOf(p)
      if (id.length === 0) {
        continue
      }
      const list: PackageDto[] | undefined = this.installedById.get(id)
      if (list === undefined) {
        this.installedById.set(id, [p])
      } else {
        list.push(p)
      }

      const ownSrc: string = UrlUtil.normalizeSourceUrl(ScraperIndex.ownSourceOf(p))
      if (ownSrc.length === 0) {
        // 旧服务端 installed 无 sourceURL：来源无法确认，绝不按 id 猜测跨索引更新
        this.unknownSourceRows.set(ScraperIndex.rowKey(p), true)
        this.uncertainSource = true
        continue
      }
      const matched: PackageDto | undefined = this.availableByKey.get(ScraperIndex.pairKey(id, ownSrc))
      if (matched !== undefined) {
        const availVer: string = ScraperIndex.versionOf(matched)
        const curVer: string = ScraperIndex.versionOf(p)
        if (availVer.length > 0 && curVer.length > 0 &&
          VersionUtil.compareVersions(availVer, curVer) > 0) {
          this.updateVersionByRow.set(ScraperIndex.rowKey(p), availVer)
        }
        const matchedSource: string = ScraperIndex.ownSourceOf(matched)
        if (matchedSource.length > 0) {
          this.updateSourceByRow.set(ScraperIndex.rowKey(p), matchedSource)
        }
      }
    }
  }

  /** 是否存在来源未知的已安装包（页面据此显示提示，不静默） */
  hasUncertainSource(): boolean {
    return this.uncertainSource
  }

  /** tab1 已安装行若因缺少 sourceURL 无法判断更新，返回明确提示；否则返回空串 */
  updateBlockedReasonForInstalled(p: PackageDto): string {
    return this.unknownSourceRows.has(ScraperIndex.rowKey(p)) ? UNKNOWN_SOURCE_UPDATE_HINT : ''
  }

  /** tab1 已安装包可更新到的版本；无更新返回空串 */
  updateVersionForInstalled(p: PackageDto): string {
    const v: string | undefined = this.updateVersionByRow.get(ScraperIndex.rowKey(p))
    return v === undefined ? '' : v
  }

  /** tab1 已安装包是否有更新 */
  hasUpdate(p: PackageDto): boolean {
    return this.updateVersionForInstalled(p).length > 0
  }

  /** tab0 可安装行：是否已安装（按 id），以及来源是否与已装记录相同 */
  installedStateForAvailable(p: PackageDto): number {
    const id: string = ScraperIndex.idOf(p)
    if (id.length === 0) {
      return INSTALLED_STATE_NONE
    }
    const list: PackageDto[] | undefined = this.installedById.get(id)
    if (list === undefined || list.length === 0) {
      return INSTALLED_STATE_NONE
    }
    const availSrc: string = this.availableNormSource(p)
    let sawOtherSource: boolean = false
    for (let i = 0; i < list.length; i++) {
      const instSrc: string = UrlUtil.normalizeSourceUrl(ScraperIndex.ownSourceOf(list[i]))
      if (instSrc.length === 0 || availSrc.length === 0) {
        // 来源未知（旧服务端）：按已安装处理，保守避免重复装包
        return INSTALLED_STATE_SAME
      }
      if (instSrc === availSrc) {
        return INSTALLED_STATE_SAME
      }
      sawOtherSource = true
    }
    return sawOtherSource ? INSTALLED_STATE_OTHER_SOURCE : INSTALLED_STATE_NONE
  }

  /**
   * 更新时传给服务端的索引地址：
   * 1) 优先取 available 中同 id 且归一化后同源那条的 sourceURL（绝不跨索引兜底）；
   * 2) 找不到再退回已安装包自己的 sourceURL；
   * 3) 都没有才用当前索引地址 currentSource（调用方传 this.source.trim()）。
   */
  updateSourceFor(p: PackageDto, currentSource: string): string {
    const fromMatched: string | undefined = this.updateSourceByRow.get(ScraperIndex.rowKey(p))
    if (fromMatched !== undefined && fromMatched.length > 0) {
      return fromMatched
    }
    const own: string = ScraperIndex.ownSourceOf(p)
    if (own.length > 0) {
      return own
    }
    const cur: string = currentSource === undefined || currentSource === null ? '' : currentSource.trim()
    return cur.length > 0 ? cur : this.currentSource
  }
}
