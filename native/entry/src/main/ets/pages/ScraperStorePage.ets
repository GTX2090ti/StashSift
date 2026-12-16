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
import { Pressable } from '../components/Pressable'
import { tapFeedback } from '../common/Haptics'
import { CacheRegistry } from '../common/CacheRegistry'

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

/** waitJob 的结果：done 完成 / failed 任务失败（带服务端原因）/ timeout 仍在运行 */
class JobWaitResult {
  state: string = 'timeout'
  error: string = ''

  constructor(state: string, error: string) {
    this.state = state
    this.error = error
  }
}

@Entry
@Component
struct ScraperStorePage {
  /** 0 = 可安装，1 = 已安装 */
  @State tab: number = 0
  @State sourceMode: string = 'default'
  @State customSource: string = ''
  @State sourceDraft: string = ''
  @State available: PackageDto[] = []
  @State installed: PackageDto[] = []
  @State query: string = ''
  @State loading: boolean = false
  /** 后台静默刷新中（导航栏下方细进度条） */
  @State refreshing: boolean = false
  @State busy: boolean = false
  @State status: string = ''
  @State statusError: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  private api(): StashApi {
    return new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
  }

  aboutToAppear(): void {
    // 索引源选择：上次选的自定义源优先，无效则回默认
    const st: AppSettings = AppSettings.instance
    this.customSource = st.scraperSourceCustom
    this.sourceMode = st.scraperSourceMode === 'custom' && this.customSource.length > 0 ? 'custom' : 'default'
    this.sourceDraft = this.customSource
    // 先把上次成功拉到的已安装 / 可用列表灌进来秒开，再后台静默刷新
    const cachedInstalled: PackageDto[] = this.listOf(ScraperStoreCache.installed)
    const cachedAvailable: PackageDto[] = this.listOf(ScraperStoreCache.available)
    if (cachedInstalled.length > 0) {
      this.installed = cachedInstalled.slice()
    }
    if (cachedAvailable.length > 0) {
      this.available = cachedAvailable.slice()
    }
    this.loadAll()
  }

  /** 运行时兜底：服务端把数组字段返回 null 时当空数组，数组内的空元素也丢掉 */
  private listOf(v: PackageDto[]): PackageDto[] {
    const out: PackageDto[] = []
    if (!Array.isArray(v)) {
      return out
    }
    for (let i = 0; i < v.length; i++) {
      if (v[i]) {
        out.push(v[i])
      }
    }
    return out
  }

  /** 手里是否已有可显示的内容（决定首屏要不要整页加载态） */
  private hasOldData(): boolean {
    return this.listOf(this.installed).length > 0 || this.listOf(this.available).length > 0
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

  /** 当前生效的索引源：自定义有效时用它，否则回官方 stable */
  private activeSource(): string {
    if (this.sourceMode === 'custom') {
      const c: string = this.customSource.trim()
      if (c.length > 0) {
        return c
      }
    }
    return DEFAULT_SOURCE
  }

  /** 安装来源：已安装包用服务端 sourceURL，索引列表用当前索引地址 */
  private sourceOf(p: PackageDto): string {
    const s: string = this.str(p.sourceURL)
    if (s.length > 0) {
      return s
    }
    return this.tab === 1 ? '' : this.activeSource()
  }

  /** 切换来源后：清掉上一来源的缓存、列表、搜索词与页签，再按新来源重拉 */
  private onSourceChanged(): void {
    ScraperStoreCache.clear()
    this.available = []
    this.installed = []
    this.query = ''
    this.tab = 0
    this.statusError = false
    this.status = ''
    this.loadAll()
  }

  private selectSourceMode(mode: string): void {
    if (mode === 'default') {
      this.useDefaultSource()
      return
    }
    if (this.customSource.length > 0) {
      this.sourceMode = 'custom'
      this.sourceDraft = this.customSource
      this.onSourceChanged()
    } else {
      this.sourceMode = 'custom'
      this.sourceDraft = ''
      this.statusError = false
      this.status = '填写 index.yml 地址后点「应用」'
    }
  }

  /** 校验并应用自定义源：去首尾空格、必须 http/https、空值不提交 */
  private applyCustomSource(): void {
    const v: string = this.sourceDraft.trim()
    if (v.length === 0) {
      this.statusError = true
      this.status = '请填写自定义 index.yml 地址'
      return
    }
    const low: string = v.toLowerCase()
    if (!low.startsWith('http://') && !low.startsWith('https://')) {
      this.statusError = true
      this.status = '地址需以 http:// 或 https:// 开头'
      return
    }
    this.customSource = v
    this.sourceDraft = v
    this.sourceMode = 'custom'
    AppSettings.instance.setScraperSource('custom', v)
    this.onSourceChanged()
  }

  private useDefaultSource(): void {
    const wasCustom: boolean = this.sourceMode === 'custom'
    this.sourceMode = 'default'
    this.sourceDraft = this.customSource
    AppSettings.instance.setScraperSource('default', this.customSource)
    if (wasCustom) {
      this.onSourceChanged()
    } else {
      this.statusError = false
      this.status = '已使用官方 stable 源'
    }
  }

  /** 来源只显示主机名，避免长 URL 撑爆一行 */
  private sourceHost(p: PackageDto): string {
    const s: string = this.sourceOf(p)
    if (s.length === 0) {
      return ''
    }
    const i: number = s.indexOf('://')
    const rest: string = i >= 0 ? s.substring(i + 3) : s
    const j: number = rest.indexOf('/')
    return j >= 0 ? rest.substring(0, j) : rest
  }

  private sleep(ms: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(() => {
        resolve()
      }, ms)
    })
  }

  /**
   * 安装 / 更新 / 卸载都是服务端后台任务，mutation 返回 job id（Stash 0.31.1 schema: ID!）。
   * 返回三种状态：done / failed（附 Job.error 原文）/ timeout（仍在跑，不能当成失败）。
   */
  private async waitJob(id: string): Promise<JobWaitResult> {
    if (id.length === 0) {
      return new JobWaitResult('done', '')
    }
    let misses: number = 0
    for (let i = 0; i < 45; i++) {
      await this.sleep(800)
      let jobs: JobDto[] = []
      try {
        const raw: JobDto[] = await this.api().jobQueue()
        // jobQueue 理论上非空；服务端异常/旧版本返回 null 时兜底为空数组
        jobs = Array.isArray(raw) ? raw : []
      } catch (e) {
        // 轮询失败只代表状态未知，不等于任务失败
        return new JobWaitResult('timeout', '')
      }
      let found: boolean = false
      for (let k = 0; k < jobs.length; k++) {
        const j: JobDto = jobs[k]
        if (!j) {
          continue
        }
        const jid: string = j.id === undefined || j.id === null ? '' : j.id
        if (jid !== id) {
          continue
        }
        found = true
        const st: string = j.status === undefined || j.status === null ? '' : j.status
        if (st === 'FINISHED') {
          return new JobWaitResult('done', '')
        }
        if (st === 'FAILED' || st === 'CANCELLED') {
          // v0.31.1 的 Job.error 是失败原因；为空时退回 description
          const err: string = j.error === undefined || j.error === null ? '' : j.error
          const desc: string = j.description === undefined || j.description === null ? '' : j.description
          return new JobWaitResult('failed', err.length > 0 ? err : desc)
        }
        // STOPPING 是中间态，继续等
      }
      if (!found) {
        misses = misses + 1
        // 连续两次都看不到任务：视为已结束（有些版本完成后立即从队列移除）
        if (misses >= 2) {
          return new JobWaitResult('done', '')
        }
      } else {
        misses = 0
      }
    }
    return new JobWaitResult('timeout', '')
  }

  /** 服务端失败原因（没有就给兜底文案） */
  private reasonOf(r: JobWaitResult): string {
    const s: string = r.error ? r.error.trim() : ''
    return s.length > 0 ? s : '服务端未提供失败原因'
  }

  /** 任务结束后的统一提示：完成 / 失败（带原因）/ 仍在运行 */
  private applyJobResult(r: JobWaitResult, job: string, name: string, successText: string): void {
    if (r.state === 'done') {
      this.statusError = false
      this.status = successText
    } else if (r.state === 'failed') {
      this.statusError = true
      this.status = L10n.translate('操作失败') + '：' + name + '（任务 #' + job + '）：' + this.reasonOf(r)
    } else {
      this.statusError = false
      this.status = '任务仍在运行（#' + job + '），可稍后到任务页查看结果'
    }
  }

  /** 已装版本（未安装返回空串） */
  private installedVersion(packageId: string): string {
    const list: PackageDto[] = this.listOf(this.installed)
    for (let i = 0; i < list.length; i++) {
      if (this.idOf(list[i]) === packageId) {
        return this.str(list[i].version)
      }
    }
    return ''
  }

  /** 索引里同 id 的包；索引缺失或 id 为空返回 null */
  private indexPackage(p: PackageDto): PackageDto | null {
    const id: string = this.idOf(p)
    if (id.length === 0) {
      return null
    }
    const list: PackageDto[] = this.listOf(this.available)
    for (let i = 0; i < list.length; i++) {
      if (this.idOf(list[i]) === id) {
        return list[i]
      }
    }
    return null
  }

  /** 索引里的新版本；索引没有该包或版本字段为空时返回空串（界面显示「未知」） */
  private indexVersion(p: PackageDto): string {
    const q: PackageDto | null = this.indexPackage(p)
    return q === null ? '' : this.str(q.version).trim()
  }

  /** 是否可更新：只判断新旧版本是否相等；任一侧未知时一律允许更新，相等视为已是最新 */
  private hasUpdate(p: PackageDto): boolean {
    const nv: string = this.indexVersion(p)
    const ov: string = this.str(p.version).trim()
    if (nv.length === 0 || ov.length === 0) {
      return true
    }
    return ov !== nv
  }

  /** 已安装行的版本展示：旧 → 新，缺失侧显示「未知」 */
  private versionFlow(p: PackageDto): string {
    const ov: string = this.str(p.version).trim()
    const nv: string = this.indexVersion(p)
    return (ov.length > 0 ? 'v' + ov : '未知') + ' → ' + (nv.length > 0 ? 'v' + nv : '未知')
  }

  /** 行内版本行：已安装页签显示版本对比，可安装页签显示索引版本 */
  private versionLine(p: PackageDto): string {
    if (this.tab === 1) {
      return this.versionFlow(p)
    }
    const v: string = this.str(p.version)
    return v.length > 0 ? 'v' + v : ''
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
    this.status = '读取已安装…'
    this.statusError = false
    try {
      const installed: PackageDto[] = this.listOf(await this.api().installedScraperPackages())
      this.status = '读取可用列表（索引可能较慢）…'
      const available: PackageDto[] = this.listOf(await this.api().availableScraperPackages(this.activeSource()))
      // 两个请求都成功再整体替换，失败时保留旧列表
      this.installed = installed
      this.available = available
      ScraperStoreCache.put(installed, available)
      this.status = '已安装 ' + installed.length.toString() +
        ' 个，可用 ' + available.length.toString() + ' 个'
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
    const msg: string = raw ? raw : ''
    const low: string = msg.toLowerCase()
    if (low.indexOf('eof') >= 0 || low.indexOf('timeout') >= 0 || low.indexOf('超时') >= 0) {
      return '连不上索引源（网络被墙或超时）：换一个能访问的索引地址再试。'
    }
    if (low.indexOf('404') >= 0) {
      return '索引地址 404：确认填的是 index.yml 的完整地址。'
    }
    if (low.indexOf('403') >= 0) {
      return '索引源返回 403：被反爬拦截，换镜像源再试。'
    }
    return '加载失败：' + msg
  }

  /** 搜索过滤 + 截断 */
  private rows(): PackageDto[] {
    const q: string = this.query.trim().toLowerCase()
    const src: PackageDto[] = this.listOf(this.tab === 0 ? this.available : this.installed)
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

  private matchedCount(): number {
    const q: string = this.query.trim().toLowerCase()
    if (q.length === 0) {
      return this.listOf(this.tab === 0 ? this.available : this.installed).length
    }
    const src: PackageDto[] = this.listOf(this.tab === 0 ? this.available : this.installed)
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
      const job: string = await this.api().installScraperPackages([id], this.activeSource())
      if (job.length === 0) {
        this.statusError = true
        this.status = L10n.translate('操作失败') + '：服务端没有返回任务'
      } else {
        this.status = L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')
        const r: JobWaitResult = await this.waitJob(job)
        try {
          this.installed = this.listOf(await this.api().installedScraperPackages())
        } catch (e) {
          // 刷新失败不覆盖任务结果提示
          hilog.warn(0x0000, 'StashSift-Store', 'refresh after job failed: %{public}s', (e as Error).message)
        }
        bumpScrapers()
        this.applyJobResult(r, job, this.nameOf(p), L10n.translate('已安装') + ' ' + this.nameOf(p))
      }
    } catch (e) {
      this.statusError = true
      this.status = L10n.translate('操作失败') + '：' + (e as Error).message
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
      const src: string = this.sourceOf(p).length > 0 ? this.sourceOf(p) : this.activeSource()
      const job: string = await this.api().uninstallScraperPackages([id], src)
      if (job.length === 0) {
        this.statusError = true
        this.status = L10n.translate('操作失败') + '：服务端没有返回任务'
      } else {
        this.status = L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')
        const r: JobWaitResult = await this.waitJob(job)
        try {
          this.installed = this.listOf(await this.api().installedScraperPackages())
        } catch (e) {
          // 刷新失败不覆盖任务结果提示
          hilog.warn(0x0000, 'StashSift-Store', 'refresh after job failed: %{public}s', (e as Error).message)
        }
        bumpScrapers()
        this.applyJobResult(r, job, this.nameOf(p),
          L10n.translate('卸载') + ' ' + this.nameOf(p) + ' · ' + L10n.translate('操作完成'))
      }
    } catch (e) {
      this.statusError = true
      this.status = L10n.translate('操作失败') + '：' + (e as Error).message
    }
    this.busy = false
  }

  private async doUpdate(p: PackageDto): Promise<void> {
    if (this.busy) {
      return
    }
    const id: string = this.idOf(p)
    if (id.length === 0) {
      return
    }
    // 更新必须知道包来自哪个索引；没有 sourceURL 就不发请求，避免空/错源失败
    const src: string = this.sourceOf(p)
    if (src.length === 0) {
      this.statusError = true
      this.status = '该包没有来源地址，无法更新，请卸载后从索引源重新安装'
      return
    }
    this.busy = true
    this.statusError = false
    this.status = L10n.translate('更新') + ' ' + this.nameOf(p) + ' …'
    try {
      const job: string = await this.api().updateScraperPackages([id], src)
      if (job.length === 0) {
        this.statusError = true
        this.status = L10n.translate('操作失败') + '：服务端没有返回任务'
      } else {
        this.status = L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')
        const r: JobWaitResult = await this.waitJob(job)
        try {
          this.installed = this.listOf(await this.api().installedScraperPackages())
        } catch (e) {
          // 刷新失败不覆盖任务结果提示
          hilog.warn(0x0000, 'StashSift-Store', 'refresh after job failed: %{public}s', (e as Error).message)
        }
        bumpScrapers()
        this.applyJobResult(r, job, this.nameOf(p),
          L10n.translate('更新') + ' ' + this.nameOf(p) + ' · ' + L10n.translate('操作完成'))
      }
    } catch (e) {
      this.statusError = true
      this.status = L10n.translate('操作失败') + '：' + (e as Error).message
    }
    this.busy = false
  }

  private confirmUninstall(p: PackageDto): void {
    AlertDialog.show({
      title: '卸载刮削器包',
      message: '会从 Stash 删除「' + this.nameOf(p) + '」的所有刮削器文件，之后刮削页里就不再有它。',
      primaryButton: { value: '取消', action: () => { } },
      secondaryButton: {
        value: '卸载',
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
  sourceChip(mode: string, label: string) {
    Pressable({
      onTap: () => {
        this.selectSourceMode(mode)
      },
      haptic: true,
      weight: 1
    }) {
      Text(label)
        .fontSize(12)
        .fontColor(this.sourceMode === mode ? Color.White : this.theme.textSecondary)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.sourceMode === mode ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .padding({ top: 7, bottom: 7 })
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
        Text(this.idOf(p) + (this.versionLine(p).length > 0 ? '  ·  ' + this.versionLine(p) : ''))
          .fontSize(10)
          .fontColor(this.theme.textSecondary)
          .width('100%')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 2 })
        if (this.sourceHost(p).length > 0) {
          Text(L10n.translate('来源') + ' ' + this.sourceHost(p))
            .fontSize(10)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .maxLines(1)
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
              Text(L10n.translate('更新'))
                .fontSize(11)
                .fontColor(this.theme.brandColor)
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            }
          } else {
            Text(L10n.translate('已是最新'))
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .opacity(0.6)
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
              .margin({ left: 6 })
          }
        }
        .margin({ left: 8 })
      } else if (this.installedVersion(this.idOf(p)).length > 0) {
        Text(L10n.translate('已安装'))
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
        title: '刮削器安装',
        subtitle: '已安装 ' + this.listOf(this.installed).length.toString() + ' 个 · 可用 ' +
          this.listOf(this.available).length.toString() + ' 个',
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
            Row({ space: 6 }) {
              this.sourceChip('default', '默认源')
              this.sourceChip('custom', '自定义')
            }
            .width('100%')
            if (this.sourceMode === 'custom') {
              TextInput({ text: this.sourceDraft, placeholder: 'https://example.com/index.yml' })
                .fontSize(11)
                .fontColor(this.theme.textPrimary)
                .placeholderColor(this.theme.textSecondary)
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .height(38)
                .width('100%')
                .margin({ top: 8 })
                .onChange((v: string) => {
                  this.sourceDraft = v
                })
              Row() {
                Text('仅支持 http/https 的 index.yml 地址')
                  .fontSize(10)
                  .fontColor(this.theme.textSecondary)
                  .layoutWeight(1)
                  .maxLines(2)
                Pressable({
                  onTap: () => {
                    this.applyCustomSource()
                  },
                  haptic: true
                }) {
                  Text('应用')
                    .fontSize(11)
                    .fontColor(this.theme.brandColor)
                    .margin({ left: 8 })
                }
                Pressable({
                  onTap: () => {
                    this.useDefaultSource()
                  },
                  haptic: true
                }) {
                  Text('恢复默认')
                    .fontSize(11)
                    .fontColor(this.theme.textSecondary)
                    .margin({ left: 10 })
                }
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              .margin({ top: 6 })
            } else {
              Row() {
                Text('CommunityScrapers 官方 stable 源（点「自定义」可换成自己的 index.yml）')
                  .fontSize(10)
                  .fontColor(this.theme.textSecondary)
                  .layoutWeight(1)
                  .maxLines(2)
                Pressable({
                  onTap: () => {
                    this.useDefaultSource()
                  },
                  haptic: true
                }) {
                  Text('恢复默认')
                    .fontSize(11)
                    .fontColor(this.theme.brandColor)
                    .margin({ left: 8 })
                }
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
            }
          }
          .width('100%')
        }

        Row() {
          TextInput({ text: this.query, placeholder: '搜索包名 / 刮削器 ID' })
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
            .maxLines(4)
        }
        if (this.matchedCount() > MAX_ROWS) {
          Text('匹配 ' + this.matchedCount().toString() + ' 个，只显示前 ' +
            MAX_ROWS.toString() + ' 个：输入关键字缩小范围')
            .fontSize(10)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .margin({ top: 4 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10 })

      List() {
        ForEach(this.rows(), (p: PackageDto) => {
          ListItem() {
            this.packageRow(p)
          }
        }, (p: PackageDto) => this.idOf(p))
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
