/**
 * StashSift — 刮削器安装（Stash 刮削器包管理）
 *
 * 数据来源：
 *   已安装 —— installedPackages(type: Scraper)
 *   可安装 —— availablePackages(type: Scraper, source: <索引 index.yml>)
 *   安装 / 卸载 / 更新 —— installPackages / uninstallPackages / updatePackages
 *
 * 装完后 Stash 会重新加载 scrapers 目录，刮削页的刮削器列表随之变化，
 * 所以这里 bumpScrapers() 通知刮削页重新拉一次。
 */
import { router } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { StashApi } from '../api/StashApi'
import { bumpScrapers } from '../common/DataVersion'
import { RADIUS_CHIP } from '../common/Responsive'
import { AppSettings } from '../settings/AppSettings'
import { PackageDto } from '../models/Models'
import { JobDto } from '../models/Models'
import { GlassCard } from '../components/GlassCard'
import { GlassNavBar } from '../components/GlassNavBar'
import { RefreshBar } from '../components/RefreshBar'
import { GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import { L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT } from '../common/L10nKeys'
import { Pressable } from '../components/Pressable'
import { tapFeedback } from '../common/Haptics'
import { CacheRegistry } from '../common/CacheRegistry'
import { UrlUtil } from '../common/UrlUtil'
import { VersionUtil } from '../common/VersionUtil'
import { ScraperIndex, INSTALLED_STATE_SAME, INSTALLED_STATE_OTHER_SOURCE } from '../common/ScraperIndex'
import { RowKeyTable } from '../common/RowKeyTable'
import { TextTemplate } from '../common/TextTemplate'
import { JobWait, JobWaitResult, WaitOutcome } from '../common/JobWait'

/** 社区刮削器索引（Stash 官方默认源） */
const DEFAULT_SOURCE: string = 'https://stashapp.github.io/CommunityScrapers/stable/index.yml'
/** 一次最多渲染多少行，避免 600+ 条同时创建组件 */
const MAX_ROWS: number = 120

/** 刮削器安装页缓存：进页面先显示上次的已安装 / 可用列表，再后台刷新 */
class ScraperStoreCache {
  static installed: PackageDto[] = []
  static available: PackageDto[] = []
  static stamp: number = 0

  static put(installed: PackageDto[], available: PackageDto[]): void {
    ScraperStoreCache.installed = installed.slice()
    ScraperStoreCache.available = available.slice()
    ScraperStoreCache.stamp = Date.now()
  }

  static clear(): void {
    ScraperStoreCache.installed = []
    ScraperStoreCache.available = []
    ScraperStoreCache.stamp = 0
  }
}

CacheRegistry.register((): void => {
  ScraperStoreCache.clear()
})

@Entry
@Component
struct ScraperStorePage {
  /** 0 = 可安装，1 = 已安装 */
  @State tab: number = 0
  @State source: string = DEFAULT_SOURCE
  @State available: PackageDto[] = []
  @State installed: PackageDto[] = []
  @State query: string = ''
  @State loading: boolean = false
  /** 后台静默刷新中（导航栏下方细进度条） */
  @State refreshing: boolean = false
  @State busy: boolean = false
  @State status: string = ''
  @State statusError: boolean = false
  /** 存在缺少 sourceURL 的已安装包（旧服务端无法判断来源与更新，需明确提示） */
  @State uncertainSource: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0
  /** loadAll 后一次性预计算的匹配索引（渲染时 O(1) 查表）；@State 保证索引更新时重绘 */
  @State index: ScraperIndex = new ScraperIndex([], [], DEFAULT_SOURCE)
  /** 数据代次：installed / available / 索引源每变一次 +1，用来判断行缓存是否过期 */
  private dataGen: number = 0
  /** 行缓存：与 ForEach 的数据源同一批算好，key 回调只按下标取（每行 O(1)） */
  private rowTable: RowKeyTable = new RowKeyTable()
  private rowsCache: PackageDto[] = []
  private rowsSig: string = ''

  private api(): StashApi {
    return new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
  }

  /** 重建匹配索引（installed / available / 索引源变化后调用） */
  private rebuildIndex(): void {
    this.index = new ScraperIndex(this.installed, this.available, this.source.trim())
    this.uncertainSource = this.index.hasUncertainSource()
    this.dataGen = this.dataGen + 1
  }

  /**
   * 唯一允许替换 installed / available 列表的入口。
   * 约束：所有对 this.installed / this.available 的整表替换都必须经过这里，
   * 由它同步调用 rebuildIndex() 递增 dataGen；绕过它直接赋值会让 rows() 的
   * tab + query + source + dataGen 缓存签名不变，列表缓存静默陈旧。
   */
  private applyLists(installed: PackageDto[], available: PackageDto[]): void {
    this.installed = installed
    this.available = available
    this.rebuildIndex()
  }

  aboutToAppear(): void {
    // 先把上次成功拉到的已安装 / 可用列表灌进来秒开，再后台静默刷新
    const cachedInstalled: PackageDto[] = ScraperStoreCache.installed.length > 0
      ? ScraperStoreCache.installed.slice() : []
    const cachedAvailable: PackageDto[] = ScraperStoreCache.available.length > 0
      ? ScraperStoreCache.available.slice() : []
    this.applyLists(cachedInstalled, cachedAvailable)
    this.loadAll()
  }

  /** 手里是否已有可显示的内容（决定首屏要不要整页加载态） */
  private hasOldData(): boolean {
    return this.installed.length > 0 || this.available.length > 0
  }

  private str(v: Object | undefined | null): string {
    if (v === undefined || v === null) {
      return ''
    }
    return v.toString()
  }

  private idOf(p: PackageDto): string {
    return this.str(p.package_id).length > 0 ? this.str(p.package_id) : this.str(p.name)
  }

  private nameOf(p: PackageDto): string {
    const n: string = this.str(p.name)
    return n.length > 0 ? n : this.idOf(p)
  }

  /** 安装来源：已安装包用服务端 sourceURL，索引列表用当前索引地址 */
  private sourceOf(p: PackageDto): string {
    const s: string = this.str(p.sourceURL).trim()
    if (s.length > 0) {
      return s
    }
    return this.tab === 1 ? '' : this.source.trim()
  }

  /** 来源只显示主机名，避免长 URL 撑爆一行 */
  private sourceHost(p: PackageDto): string {
    return UrlUtil.sourceHost(this.sourceOf(p))
  }

  private sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(() => {
        resolve()
      }, ms)
    })
  }

  /**
   * 安装 / 更新 / 卸载都是服务端后台任务，mutation 返回 job id（Stash 0.31 schema: ID!）。
   * 用 JobWait 状态机等任务结束：连续 3 次拉队列抛错判失败；连续 2 轮队列未见任务
   * 改查 jobStatus 终态，仍不确定时返回 UNCONFIRMED（不谎报成功）。
   */
  private async waitJob(id: string): Promise<JobWaitResult> {
    return await JobWait.waitResult(
      id,
      (): Promise<JobDto[]> => this.api().jobQueue(),
      (jobId: string): Promise<string> => this.api().jobStatus(jobId),
      (ms: number): Promise<void> => this.sleep(ms)
    )
  }

  /** 已装行是否可更新：查预计算表（id + 归一化来源 + 当前版本） */
  private hasUpdate(p: PackageDto): boolean {
    return this.index.hasUpdate(p)
  }

  /** 已装行可更新到的版本（无更新为空串） */
  private updateVersion(p: PackageDto): string {
    return this.index.updateVersionForInstalled(p)
  }

  /** 已装行因缺少 sourceURL 无法判断更新时的明确提示（无则为空串） */
  private updateBlockedReason(p: PackageDto): string {
    return this.index.updateBlockedReasonForInstalled(p)
  }

  /** tab0 行是否已安装 / 是否来自其它来源（按 id 命中，来源比较用归一化 URL） */
  private installedState(p: PackageDto): number {
    return this.index.installedStateForAvailable(p)
  }

  /** 显示用版本号：统一带 v 前缀（原本就有 v/V 就不重复加） */
  private versionLabel(v: string): string {
    return VersionUtil.versionLabel(v)
  }

  private async loadAll(): Promise<void> {
    if (this.loading || this.refreshing) {
      return
    }
    const hadData: boolean = this.hasOldData()
    if (hadData) {
      this.refreshing = true
    } else {
      this.loading = true
    }
    this.status = L10n.translate('读取已安装…')
    this.statusError = false
    try {
      const installed: PackageDto[] = await this.api().installedScraperPackages()
      this.status = L10n.translate('读取可用列表（索引可能较慢）…')
      const available: PackageDto[] = await this.api().availableScraperPackages(this.source.trim())
      // 两个请求都成功再整体替换，失败时保留旧列表（替换必须走 applyLists）
      this.applyLists(installed, available)
      ScraperStoreCache.put(installed, available)
      this.status = TextTemplate.fill(L10n.translate('已安装 {0} 个，可用 {1} 个'),
        [this.installed.length.toString(), this.available.length.toString()])
    } catch (e) {
      const msg: string = (e as Error).message
      hilog.warn(0x0000, 'StashSift-Store', 'load failed: %{public}s', msg)
      this.statusError = true
      this.status = this.humanError(msg)
    } finally {
      this.loading = false
      this.refreshing = false
    }
  }

  private humanError(raw: string): string {
    const low: string = raw.toLowerCase()
    if (low.indexOf('eof') >= 0 || low.indexOf('timeout') >= 0 || low.indexOf('超时') >= 0) {
      return L10n.translate('连不上索引源（网络被墙或超时）：换一个能访问的索引地址再试。')
    }
    if (low.indexOf('404') >= 0) {
      return L10n.translate('索引地址 404：确认填的是 index.yml 的完整地址。')
    }
    if (low.indexOf('403') >= 0) {
      return L10n.translate('索引源返回 403：被反爬拦截，换镜像源再试。')
    }
    return TextTemplate.fill(L10n.translate('加载失败：{0}'), [raw])
  }

  /** 搜索过滤 + 截断 */
  private filterRows(): PackageDto[] {
    const q: string = this.query.trim().toLowerCase()
    const src: PackageDto[] = this.tab === 0 ? this.available : this.installed
    const out: PackageDto[] = []
    for (let i = 0; i < src.length && out.length < MAX_ROWS; i++) {
      const id: string = this.idOf(src[i]).toLowerCase()
      const nm: string = this.nameOf(src[i]).toLowerCase()
      if (q.length === 0 || id.indexOf(q) >= 0 || nm.indexOf(q) >= 0) {
        out.push(src[i])
      }
    }
    return out
  }

  /** 行 key 基：id + 归一化来源 + 当前版本 + 状态（状态翻转时强制重建行，避免更新按钮陈旧渲染） */
  private rowKeyBase(p: PackageDto): string {
    const src: string = this.tab === 1
      ? UrlUtil.normalizeSourceUrl(this.str(p.sourceURL))
      : UrlUtil.normalizeSourceUrl(this.sourceOf(p))
    // state 直接取自索引查表（O(1)），不在 key 里重算版本
    const state: string = this.tab === 1 ? this.updateVersion(p) : this.installedState(p).toString()
    return RowKeyTable.base(this.idOf(p), src, this.str(p.version), state)
  }

  /** 数据签名：任一输入变化就重算行与 key（避免每次渲染都重新过滤 + 拼 key） */
  private rowsSignature(): string {
    return this.tab.toString() + '\u0000' + this.query + '\u0000' + this.source + '\u0000' +
      this.dataGen.toString()
  }

  /**
   * 当前要渲染的行：与行 key 表同一批算出并缓存。
   * 每行 key 只算一次（O(n) 总代价），ForEach 的 key 回调按下标取（O(1)），
   * 重复项的稳定后缀也在同一次遍历里分配。
   */
  private rows(): PackageDto[] {
    const sig: string = this.rowsSignature()
    if (sig === this.rowsSig) {
      return this.rowsCache
    }
    const list: PackageDto[] = this.filterRows()
    const bases: string[] = []
    for (let i = 0; i < list.length; i++) {
      bases.push(this.rowKeyBase(list[i]))
    }
    this.rowTable.build(list, bases)
    this.rowsCache = list
    this.rowsSig = sig
    return list
  }

  /** 第 idx 行的 key（O(1)） */
  private rowKeyAt(idx: number): string {
    // 先确保行缓存与当前数据一致（首次渲染时 ForEach 的数据源可能还没调用 rows()）
    this.rows()
    const k: string = this.rowTable.keyAt(idx)
    return k.length > 0 ? k : 'row|' + idx.toString()
  }

  private matchedCount(): number {
    const q: string = this.query.trim().toLowerCase()
    if (q.length === 0) {
      return this.tab === 0 ? this.available.length : this.installed.length
    }
    const src: PackageDto[] = this.tab === 0 ? this.available : this.installed
    let n: number = 0
    for (let i = 0; i < src.length; i++) {
      const id: string = this.idOf(src[i]).toLowerCase()
      const nm: string = this.nameOf(src[i]).toLowerCase()
      if (id.indexOf(q) >= 0 || nm.indexOf(q) >= 0) {
        n = n + 1
      }
    }
    return n
  }

  /** 重拉已安装列表；失败只返回 false，保留旧列表，不把已成功的操作改判成失败 */
  private async refreshInstalled(): Promise<boolean> {
    try {
      const list: PackageDto[] = await this.api().installedScraperPackages()
      this.applyLists(list, this.available)
      ScraperStoreCache.installed = list.slice()
      ScraperStoreCache.stamp = Date.now()
      return true
    } catch (e) {
      hilog.warn(0x0000, 'StashSift-Store', 'refresh installed failed: %{public}s', (e as Error).message)
      return false
    }
  }

  /** 任务提交后：等任务结果 → 刷新列表（刷新失败与操作失败分离） */
  private async handleJobResult(job: string, p: PackageDto, okText: string): Promise<void> {
    const result: JobWaitResult = await this.waitJob(job)
    const outcome: WaitOutcome = result.outcome
    if (outcome === WaitOutcome.SUCCESS) {
      bumpScrapers()
      const refreshed: boolean = await this.refreshInstalled()
      if (refreshed) {
        this.statusError = false
        this.status = okText
      } else {
        this.statusError = true
        this.status = L10n.translate('操作已完成，但列表刷新失败')
      }
      return
    }
    if (outcome === WaitOutcome.FAILED || outcome === WaitOutcome.CANCELLED) {
      await this.refreshInstalled()
      this.statusError = true
      // 终态（FINISHED / FAILED / CANCELLED / STOPPING）写进文案：用户能分辨「失败」与「被取消」
      const terminal: string = result.terminalStatus
      const cancelled: boolean = outcome === WaitOutcome.CANCELLED
      let head: string = cancelled ? L10n.translate('已取消') : L10n.translate('操作失败')
      if (terminal.length > 0) {
        head = TextTemplate.fill(
          cancelled ? L10n.translate('已取消（{0}）') : L10n.translate('操作失败（{0}）'), [terminal])
      }
      // 括号与冒号全部来自同一语言的模板，避免英文界面出现半角 / 全角混排
      this.status = TextTemplate.fill(L10n.translate('{0}：{1}（任务 #{2}）'),
        [head, this.nameOf(p), job])
      return
    }
    // 操作已提交但状态未确认：不谎报成功，也不直接判失败
    await this.refreshInstalled()
    this.statusError = true
    this.status = TextTemplate.fill(L10n.translate('操作已提交，状态未确认（任务 #{0}）'), [job])
  }

  private async doInstall(p: PackageDto): Promise<void> {
    if (this.busy) {
      return
    }
    const id: string = this.idOf(p)
    if (id.length === 0) {
      return
    }
    this.busy = true
    this.statusError = false
    this.status = L10n.translate('安装') + ' ' + this.nameOf(p) + ' …'
    try {
      const job: string = await this.api().installScraperPackages([id], this.source.trim())
      if (job.length === 0) {
        this.statusError = true
        this.status = TextTemplate.fill(L10n.translate('操作失败：{0}'), [L10n.translate('服务端没有返回任务')])
      } else {
        this.status = TextTemplate.fill(L10n.translate('已提交（#{0}），等待完成…'), [job])
        await this.handleJobResult(job, p, L10n.translate('已安装') + ' ' + this.nameOf(p))
      }
    } catch (e) {
      this.statusError = true
      this.status = TextTemplate.fill(L10n.translate('操作失败：{0}'), [(e as Error).message])
    }
    this.busy = false
  }

  private async doUninstall(p: PackageDto): Promise<void> {
    if (this.busy) {
      return
    }
    const id: string = this.idOf(p)
    if (id.length === 0) {
      return
    }
    this.busy = true
    this.statusError = false
    this.status = L10n.translate('卸载') + ' ' + this.nameOf(p) + ' …'
    try {
      const src: string = this.sourceOf(p).length > 0 ? this.sourceOf(p) : this.source.trim()
      const job: string = await this.api().uninstallScraperPackages([id], src)
      if (job.length === 0) {
        this.statusError = true
        this.status = TextTemplate.fill(L10n.translate('操作失败：{0}'), [L10n.translate('服务端没有返回任务')])
      } else {
        this.status = TextTemplate.fill(L10n.translate('已提交（#{0}），等待完成…'), [job])
        await this.handleJobResult(job, p,
          L10n.translate('卸载') + ' ' + this.nameOf(p) + ' · ' + L10n.translate('操作完成'))
      }
    } catch (e) {
      this.statusError = true
      this.status = TextTemplate.fill(L10n.translate('操作失败：{0}'), [(e as Error).message])
    }
    this.busy = false
  }

  /**
   * 更新时传给服务端的索引地址：
   * 1) 优先取 available 中「同 id + 归一化后同源」那条的 sourceURL（绝不跨索引兜底）；
   * 2) 找不到再退回已安装包自己的 sourceURL；
   * 3) 都没有才用当前索引地址 this.source.trim()。
   */
  private updateSource(p: PackageDto): string {
    return this.index.updateSourceFor(p, this.source.trim())
  }

  private async doUpdate(p: PackageDto): Promise<void> {
    if (this.busy) {
      return
    }
    const id: string = this.idOf(p)
    if (id.length === 0) {
      return
    }
    this.busy = true
    this.statusError = false
    this.status = L10n.translate('更新') + ' ' + this.nameOf(p) + ' …'
    try {
      const src: string = this.updateSource(p)
      const job: string = await this.api().updateScraperPackages([id], src)
      if (job.length === 0) {
        this.statusError = true
        this.status = TextTemplate.fill(L10n.translate('操作失败：{0}'), [L10n.translate('服务端没有返回任务')])
      } else {
        this.status = TextTemplate.fill(L10n.translate('已提交（#{0}），等待完成…'), [job])
        await this.handleJobResult(job, p,
          L10n.translate('更新') + ' ' + this.nameOf(p) + ' · ' + L10n.translate('操作完成'))
      }
    } catch (e) {
      this.statusError = true
      this.status = TextTemplate.fill(L10n.translate('操作失败：{0}'), [(e as Error).message])
    }
    this.busy = false
  }

  private confirmUninstall(p: PackageDto): void {
    AlertDialog.show({
      title: L10n.translate('卸载刮削器包'),
      message: TextTemplate.fill(L10n.translate('会从 Stash 删除「{0}」的所有刮削器文件，之后刮削页里就不再有它。'),
        [this.nameOf(p)]),
      primaryButton: { value: L10n.translate('取消'), action: () => { } },
      secondaryButton: {
        value: L10n.translate('卸载'),
        fontColor: '#FFE84026',
        action: () => {
          this.doUninstall(p)
        }
      }
    })
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  @Builder
  tabChip(t: number, label: string) {
    Pressable({
      onTap: () => {
        this.tab = t
        this.query = ''
      },
      haptic: true,
      weight: 1
    }) {
      Text(label)
        .fontSize(14)
        .fontColor(this.tab === t ? Color.White : this.theme.textSecondary)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.tab === t ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(8)
        .padding({ top: 9, bottom: 9 })
        .width('100%')
    }
  }

  @Builder
  packageRow(p: PackageDto) {
    Row() {
      Column() {
        Text(this.nameOf(p))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
          .width('100%')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.idOf(p) + (this.str(p.version).length > 0 ? '  ·  ' + this.versionLabel(this.str(p.version)) : ''))
          .fontSize(10)
          .fontColor(this.theme.textSecondary)
          .width('100%')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 2 })
        if (this.tab === 1 && this.hasUpdate(p)) {
          Text(this.versionLabel(this.str(p.version)) + ' → ' +
            this.versionLabel(this.updateVersion(p)))
            .fontSize(10)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 1 })
        }
        if (this.sourceHost(p).length > 0) {
          Text(L10n.translate('来源') + ' ' + this.sourceHost(p))
            .fontSize(10)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 1 })
        }
        if (this.tab === 1 && this.updateBlockedReason(p).length > 0) {
          Text(L10n.translate(L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT))
            .fontSize(10)
            .fontColor('#FFB020')
            .width('100%')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 1 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.tab === 1) {
        Row() {
          if (this.hasUpdate(p)) {
            Pressable({
              onTap: () => {
                this.doUpdate(p)
              },
              haptic: true
            }) {
              Text(L10n.translate('更新到') + ' ' +
                this.versionLabel(this.updateVersion(p)))
                .fontSize(11)
                .fontColor(this.theme.brandColor)
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            }
          }
          Pressable({
            onTap: () => {
              this.confirmUninstall(p)
            },
            haptic: true
          }) {
            Text(L10n.translate('卸载'))
              .fontSize(11)
              .fontColor('#FFE84026')
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .margin({ left: this.hasUpdate(p) ? 6 : 0 })
          }
        }
        .margin({ left: 8 })
      } else if (this.installedState(p) === INSTALLED_STATE_SAME) {
        Text(L10n.translate('已安装'))
          .fontSize(11)
          .fontColor(this.theme.textSecondary)
          .backgroundColor(this.theme.chipBg)
          .borderRadius(RADIUS_CHIP)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .margin({ left: 8 })
      } else if (this.installedState(p) === INSTALLED_STATE_OTHER_SOURCE) {
        Text(L10n.translate('已安装（其它来源）'))
          .fontSize(11)
          .fontColor(this.theme.textSecondary)
          .backgroundColor(this.theme.chipBg)
          .borderRadius(RADIUS_CHIP)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .margin({ left: 8 })
      } else {
        Pressable({
          onTap: () => {
            this.doInstall(p)
          },
          haptic: true
        }) {
          Text(this.busy ? '…' : L10n.translate('安装'))
            .fontSize(11)
            .fontColor(Color.White)
            .backgroundColor(this.busy ? this.theme.textSecondary : this.theme.brandColor)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 12, right: 12, top: 5, bottom: 5 })
            .margin({ left: 8 })
        }
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ top: 8, bottom: 8 })
    .border({ width: { bottom: 1 }, color: this.theme.cardBorder })
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('刮削器安装'),
        subtitle: TextTemplate.fill(L10n.translate('已安装 {0} 个 · 可用 {1} 个'),
          [this.installed.length.toString(), this.available.length.toString()]),
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      // 后台静默刷新：有旧列表时只在导航栏下方显示一条细进度条
      RefreshBar({ visible: this.refreshing, color: this.theme.brandColor })

      Column() {
        Row({ space: 6 }) {
          this.tabChip(0, L10n.translate('可安装'))
          this.tabChip(1, L10n.translate('已安装'))
        }
        .width('100%')
        .margin({ bottom: 10 })

        GlassCard({ style: GlassStyle.THIN, title: L10n.translate('索引源'), theme: this.theme }) {
          Column() {
            TextInput({ text: this.source, placeholder: L10n.translate('index.yml 地址') })
              .fontSize(11)
              .fontColor(this.theme.textPrimary)
              .placeholderColor(this.theme.textSecondary)
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
              .height(38)
              .width('100%')
              .onChange((v: string) => {
                this.source = v
              })
            Row() {
              Text(L10n.translate('官方源连不上时，换一个能访问的 index.yml 镜像地址'))
                .fontSize(10)
                .fontColor(this.theme.textSecondary)
                .layoutWeight(1)
                .maxLines(2)
              Pressable({
                onTap: () => {
                  this.source = DEFAULT_SOURCE
                },
                haptic: true
              }) {
                Text(L10n.translate('重置'))
                  .fontSize(11)
                  .fontColor(this.theme.brandColor)
                  .margin({ left: 8 })
              }
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
            .margin({ top: 6 })
          }
          .width('100%')
        }

        Row() {
          TextInput({ text: this.query, placeholder: L10n.translate('搜索包名 / 刮削器 ID') })
            .fontSize(12)
            .fontColor(this.theme.textPrimary)
            .placeholderColor(this.theme.textSecondary)
            .backgroundColor(this.theme.chipBg)
            .borderRadius(RADIUS_CHIP)
            .height(36)
            .layoutWeight(1)
            .onChange((v: string) => {
              this.query = v
            })
        }
        .width('100%')
        .margin({ top: 10 })

        if (this.status.length > 0) {
          Text(this.status)
            .fontSize(11)
            .fontColor(this.statusError ? '#FFE84026' : '#FF64BB5C')
            .width('100%')
            .margin({ top: 8 })
            .maxLines(3)
        }
        if (this.uncertainSource) {
          Text(L10n.translate('部分已安装刮削器的来源未知，无法判断更新'))
            .fontSize(11)
            .fontColor('#FFB020')
            .width('100%')
            .margin({ top: 4 })
            .maxLines(2)
        }
        if (this.matchedCount() > MAX_ROWS) {
          Text(TextTemplate.fill(L10n.translate('匹配 {0} 个，只显示前 {1} 个：输入关键字缩小范围'),
            [this.matchedCount().toString(), MAX_ROWS.toString()]))
            .fontSize(10)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .margin({ top: 4 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10 })

      List() {
        ForEach(this.rows(), (p: PackageDto, idx: number) => {
          ListItem() {
            this.packageRow(p)
          }
        }, (p: PackageDto, idx: number) => this.rowKeyAt(idx))
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: 16, top: 6, bottom: 12 })
      .scrollBar(BarState.Off)

      Row() {
        Button((this.loading || this.refreshing) ? L10n.translate('加载中…') : L10n.translate('刷新列表'))
          .layoutWeight(2)
          .height(46)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .backgroundColor((this.loading || this.refreshing) ? this.theme.textSecondary : this.theme.brandColor)
          .borderRadius(12)
          .enabled(!(this.loading || this.refreshing))
          .onClick(() => {
            tapFeedback()
            this.loadAll()
          })
        Button(L10n.translate('返回'))
          .layoutWeight(1)
          .height(46)
          .fontSize(15)
          .fontColor(this.theme.textPrimary)
          .backgroundColor(this.theme.chipBg)
          .borderRadius(12)
          .margin({ left: 8 })
          .onClick(() => {
            tapFeedback()
            router.back()
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 16 })
      .backgroundColor(this.theme.cardBg)
      .border({ width: { top: 1 }, color: this.theme.cardBorder })
      .backgroundEffect({ radius: 24, saturation: 1.35 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 160,
      colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
