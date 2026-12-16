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
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  private api(): StashApi {
    return new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
  }

  aboutToAppear(): void {
    // 先把上次成功拉到的已安装 / 可用列表灌进来秒开，再后台静默刷新
    if (ScraperStoreCache.installed.length > 0) {
      this.installed = ScraperStoreCache.installed.slice()
    }
    if (ScraperStoreCache.available.length > 0) {
      this.available = ScraperStoreCache.available.slice()
    }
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
    const s: string = this.str(p.sourceURL)
    if (s.length > 0) {
      return s
    }
    return this.tab === 1 ? '' : this.source.trim()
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
   * 安装 / 更新 / 卸载都是服务端后台任务，mutation 返回 job id（Stash 0.31 schema: ID!）。
   * 等任务结束（或从队列消失）后再刷新已安装列表。
   * 拉队列单次抛错不算失败（网络抖动），连续 3 次才判失败；总轮询轮数不变。
   */
  private async waitJob(id: string): Promise<boolean> {
    if (id.length === 0) {
      return true
    }
    let misses: number = 0
    let errors: number = 0
    for (let i = 0; i < 45; i++) {
      await this.sleep(800)
      let jobs: JobDto[] = []
      try {
        jobs = await this.api().jobQueue()
        errors = 0
      } catch (e) {
        // 单次抖动不算失败：连续 3 次拉不到队列才判失败
        errors = errors + 1
        if (errors >= 3) {
          return false
        }
        continue
      }
      let found: boolean = false
      for (let k = 0; k < jobs.length; k++) {
        const j: JobDto = jobs[k]
        const jid: string = j.id === undefined || j.id === null ? '' : j.id
        if (jid !== id) {
          continue
        }
        found = true
        const st: string = j.status === undefined || j.status === null ? '' : j.status
        if (st === 'FINISHED') {
          return true
        }
        if (st === 'FAILED' || st === 'CANCELLED' || st === 'STOPPED') {
          return false
        }
      }
      if (!found) {
        misses = misses + 1
        // 连续两次都看不到任务：视为已结束（有些版本完成后立即从队列移除）
        if (misses >= 2) {
          return true
        }
      } else {
        misses = 0
      }
    }
    return false
  }

  /** 已装版本（未安装返回空串）。跨索引匹配：同一 package_id 可能同时装在多个索引下，按 (id + sourceURL) 匹配 */
  private installedVersion(packageId: string, sourceURL: string): string {
    for (let i = 0; i < this.installed.length; i++) {
      if (this.idOf(this.installed[i]) === packageId && this.str(this.installed[i].sourceURL) === sourceURL) {
        return this.str(this.installed[i].version)
      }
    }
    return ''
  }

  /** 可用列表里同 id 同索引包的版本（找不到返回空串） */
  private availableVersion(packageId: string, sourceURL: string): string {
    for (let i = 0; i < this.available.length; i++) {
      if (this.idOf(this.available[i]) === packageId && this.str(this.available[i].sourceURL) === sourceURL) {
        return this.str(this.available[i].version)
      }
    }
    return ''
  }

  /**
   * 版本比较：>0 表示 a 更新，<0 表示 b 更新，0 相等。
   * 去开头的 v/V 前缀，按 . 分段，每段取开头的连续数字，缺段按 0（1.2 == 1.2.0）。
   */
  private compareVersions(a: string, b: string): number {
    const pa: number[] = this.versionParts(a)
    const pb: number[] = this.versionParts(b)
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
  private versionParts(v: string): number[] {
    let s: string = v.trim()
    if (s.length > 0 && (s.charAt(0) === 'v' || s.charAt(0) === 'V')) {
      s = s.substring(1)
    }
    const segs: string[] = s.split('.')
    const out: number[] = []
    for (let i = 0; i < segs.length; i++) {
      out.push(this.leadingNumber(segs[i]))
    }
    return out
  }

  /** 取一段开头的连续数字（2-beta -> 2），整段无数字按 0 */
  private leadingNumber(seg: string): number {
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
  private versionLabel(v: string): string {
    const s: string = v.trim()
    if (s.length > 0 && (s.charAt(0) === 'v' || s.charAt(0) === 'V')) {
      return s
    }
    return 'v' + s
  }

  /**
   * 已安装的包是否有可用更新（可用版本更高才算）。
   * 按 (package_id + sourceURL) 匹配：不同索引可能有同 id 不同版本号的包
   * （如 avbase 在 GTX2090ti 索引是 v1.0.1、community 索引是 v33858911），
   * 只跟「同一索引里的可用版本」比，避免把别的索引版本误判成更新。
   */
  private hasUpdate(p: PackageDto): boolean {
    const id: string = this.idOf(p)
    if (id.length === 0) {
      return false
    }
    const src: string = this.str(p.sourceURL)
    if (src.length === 0) {
      return false
    }
    const avail: string = this.availableVersion(id, src)
    if (avail.length === 0) {
      return false
    }
    const cur: string = this.installedVersion(id, src)
    if (cur.length === 0) {
      return false
    }
    return this.compareVersions(avail, cur) > 0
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
      const installed: PackageDto[] = await this.api().installedScraperPackages()
      this.status = '读取可用列表（索引可能较慢）…'
      const available: PackageDto[] = await this.api().availableScraperPackages(this.source.trim())
      // 两个请求都成功再整体替换，失败时保留旧列表
      this.installed = installed
      this.available = available
      ScraperStoreCache.put(installed, available)
      this.status = '已安装 ' + this.installed.length.toString() +
        ' 个，可用 ' + this.available.length.toString() + ' 个'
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
      return '连不上索引源（网络被墙或超时）：换一个能访问的索引地址再试。'
    }
    if (low.indexOf('404') >= 0) {
      return '索引地址 404：确认填的是 index.yml 的完整地址。'
    }
    if (low.indexOf('403') >= 0) {
      return '索引源返回 403：被反爬拦截，换镜像源再试。'
    }
    return '加载失败：' + raw
  }

  /** 搜索过滤 + 截断 */
  private rows(): PackageDto[] {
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
        this.status = L10n.translate('操作失败') + '：服务端没有返回任务'
      } else {
        this.status = L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')
        const ok: boolean = await this.waitJob(job)
        this.installed = await this.api().installedScraperPackages()
        bumpScrapers()
        if (ok) {
          this.status = L10n.translate('已安装') + ' ' + this.nameOf(p)
        } else {
          this.statusError = true
          this.status = L10n.translate('操作失败') + '：' + this.nameOf(p) + '（任务 #' + job + '）'
        }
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
      const src: string = this.sourceOf(p).length > 0 ? this.sourceOf(p) : this.source.trim()
      const job: string = await this.api().uninstallScraperPackages([id], src)
      if (job.length === 0) {
        this.statusError = true
        this.status = L10n.translate('操作失败') + '：服务端没有返回任务'
      } else {
        this.status = L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')
        const ok: boolean = await this.waitJob(job)
        this.installed = await this.api().installedScraperPackages()
        bumpScrapers()
        if (ok) {
          this.status = L10n.translate('卸载') + ' ' + this.nameOf(p) + ' · ' + L10n.translate('操作完成')
        } else {
          this.statusError = true
          this.status = L10n.translate('操作失败') + '：' + this.nameOf(p) + '（任务 #' + job + '）'
        }
      }
    } catch (e) {
      this.statusError = true
      this.status = L10n.translate('操作失败') + '：' + (e as Error).message
    }
    this.busy = false
  }

  /**
   * 更新时传给服务端的索引地址：优先用可用列表里同 id 同索引那条的 sourceURL
   * （即本次刷新用的索引地址），找不到同款才退回已安装包自己的 sourceURL。
   */
  private updateSource(p: PackageDto): string {
    const id: string = this.idOf(p)
    for (let i = 0; i < this.available.length; i++) {
      if (this.idOf(this.available[i]) === id && this.str(this.available[i].sourceURL) === this.str(p.sourceURL)) {
        return this.str(this.available[i].sourceURL)
      }
    }
    const own: string = this.sourceOf(p)
    return own.length > 0 ? own : this.source.trim()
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
        this.status = L10n.translate('操作失败') + '：服务端没有返回任务'
      } else {
        this.status = L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')
        const ok: boolean = await this.waitJob(job)
        this.installed = await this.api().installedScraperPackages()
        bumpScrapers()
        if (ok) {
          this.status = L10n.translate('更新') + ' ' + this.nameOf(p) + ' · ' + L10n.translate('操作完成')
        } else {
          this.statusError = true
          this.status = L10n.translate('操作失败') + '：' + this.nameOf(p) + '（任务 #' + job + '）'
        }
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
          Text(this.versionLabel(this.installedVersion(this.idOf(p), this.str(p.sourceURL))) + ' → ' +
            this.versionLabel(this.availableVersion(this.idOf(p), this.str(p.sourceURL))))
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
                this.versionLabel(this.availableVersion(this.idOf(p), this.str(p.sourceURL))))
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
      } else if (this.installedVersion(this.idOf(p), this.str(p.sourceURL)).length > 0) {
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
        subtitle: '已安装 ' + this.installed.length.toString() + ' 个 · 可用 ' +
          this.available.length.toString() + ' 个',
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
            TextInput({ text: this.source, placeholder: 'index.yml 地址' })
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
              Text('官方源连不上时，换一个能访问的 index.yml 镜像地址')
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
                Text('重置')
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
            .maxLines(3)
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
