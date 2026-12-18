/**
 * StashSift — 收藏页（短片 / 演员 / 工作室）
 *
 * 短片页签的「收藏」= 打上 FAVORITE 标签 + custom_fields.favorite_at，
 * 与「已整理（organized）」是两套独立标记；标签缺失时首次收藏会自动创建。
 * 短片页签与「短片」列表页保持同一套网格卡片样式。
 * 三个页签各有独立的排序字段与方向，互不影响。
 */
import { router } from '@kit.ArkUI'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Scene, SceneDto, PerformerDto, StudioDto } from '../models/Models'
import { AuthImage } from '../components/AuthImage'
import { ScrollMemory } from '../common/ScrollMemory'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassDock } from '../components/GlassDock'
import { GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import { FavoritesCache } from '../common/FavoritesCache'
import { SortBar } from '../components/SortBar'
import { SortOption, SCENE_FAV_SORTS, PERFORMER_SORTS, STUDIO_SORTS } from '../common/Sorts'
import { tapFeedback } from '../common/Haptics'
import { Pressable } from '../components/Pressable'
import {
  layoutFor, columnsTemplate, RADIUS_XS, RADIUS_S, RADIUS_CHIP, RADIUS_CARD,
  PAD_PAGE, GAP_S, GAP_M
} from '../common/Responsive'

@Entry
@Component
struct FavoritesPage {
  @State tab: number = 0
  /** 下拉刷新中（Refresh 双向绑定） */
  @State refreshing: boolean = false
  @State scenes: Scene[] = []
  @State loading: boolean = false
  @State hasMore: boolean = true
  @State errorText: string = ''
  @State performers: PerformerDto[] = []
  @State perfLoading: boolean = false
  @State perfHasMore: boolean = true
  private perfPage: number = 1
  @State studios: StudioDto[] = []
  @State studioLoading: boolean = false
  private studioLoaded: boolean = false
  @State sortLabel: string = '收藏时间'
  @State sortIndex: number = 0
  private sortField: string = 'favorite_at'
  @State sortDir: string = 'DESC'
  /** 演员页签独立的排序（空字符串方向 = 跟随选项自带默认方向） */
  @State perfSortIndex: number = 0
  @State perfSortDir: string = ''
  /** 工作室页签独立的排序：默认「短片数 DESC」，即页签本来的「按作品数排行」 */
  @State studioSortIndex: number = 2
  @State studioSortDir: string = ''
  private page: number = 1
  /** 统一的刷新入口：同一时刻只允许一个刷新在飞，避免重复请求 */
  private inflight: Promise<void> | null = null
  /** 本次刷新原因：enter / tab / sort / pull / version / retry（只用于打点） */
  private refreshReason: string = 'enter'
  private readonly scenePageSize: number = 24
  private readonly perfPageSize: number = 30
  private scroller: Scroller = new Scroller()
  @StorageProp('winWidthVp') winW: number = 365
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0
  private tabs: string[] = ['短片', '演员', '工作室']

  aboutToAppear(): void {
    // 先把上一次成功拉到的数据灌进来秒开（组件重建后 @State 已丢，静态缓存还在），
    // 再走统一刷新入口；新鲜就跳过网络，过期就后台静默刷新。
    this.hydrateFromCache()
    this.restoreFavoritesScroll()
    this.refreshReason = 'enter'
    this.refreshCurrent(false)
  }

  /** 用进程内缓存恢复三个页签的数据与分页位置（缓存里没有就保持空） */
  private hydrateFromCache(): void {
    if (FavoritesCache.scenesLoaded) {
      this.scenes = FavoritesCache.scenes.slice()
      if (this.scenes.length > 0) {
        this.page = Math.ceil(this.scenes.length / this.scenePageSize) + 1
        this.hasMore = this.scenes.length % this.scenePageSize === 0
      }
    }
    if (FavoritesCache.performersLoaded) {
      this.performers = FavoritesCache.performers.slice()
      if (this.performers.length > 0) {
        this.perfPage = Math.ceil(this.performers.length / this.perfPageSize) + 1
        this.perfHasMore = this.performers.length % this.perfPageSize === 0
      }
    }
    if (FavoritesCache.studiosLoaded) {
      this.studios = FavoritesCache.studios.slice()
      this.studioLoaded = true
    }
  }

  private favKey(idx: number): string {
    if (idx === 1) {
      return 'favPerformers'
    }
    if (idx === 2) {
      return 'favStudios'
    }
    return 'favScenes'
  }

  private restoreFavoritesScroll(): void {
    ScrollMemory.restore(this.scroller, this.favKey(this.tab))
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
    // 返回本页要看到最新数据，但不能清空重拉（清空会让网格回到顶部）——走统一刷新
    this.refreshReason = 'enter'
    this.refreshCurrent(false)
  }

  /* ---------------- 统一刷新入口 ---------------- */

  /** 所有刷新触发点都走这里：同一时刻只跑一个，避免并发重复请求 */
  private async refreshCurrent(force: boolean): Promise<void> {
    if (this.inflight !== null) {
      return this.inflight
    }
    const p: Promise<void> = this.doRefresh(force)
    this.inflight = p
    try {
      await p
    } finally {
      this.inflight = null
    }
  }

  /** 按当前页签分派；force=false 时命中新鲜缓存就直接跳过（完全不发请求） */
  private async doRefresh(force: boolean): Promise<void> {
    if (this.tab === 0) {
      if (!force &&
        FavoritesCache.isFresh('scenes', this.sceneVersion, this.scenesSortKey(), FavoritesCache.TTL_MS)) {
        console.info('[FavoritesPage] skip scenes reason=' + this.refreshReason + ' (fresh)')
        return
      }
      await this.softRefreshScenes()
    } else if (this.tab === 1) {
      if (!force &&
        FavoritesCache.isFresh('performers', this.sceneVersion, this.perfSortKey(), FavoritesCache.TTL_MS)) {
        console.info('[FavoritesPage] skip performers reason=' + this.refreshReason + ' (fresh)')
        return
      }
      await this.softRefreshPerformers()
    } else {
      if (!force &&
        FavoritesCache.isFresh('studios', this.sceneVersion, this.studioSortKey(), FavoritesCache.TTL_MS)) {
        console.info('[FavoritesPage] skip studios reason=' + this.refreshReason + ' (fresh)')
        return
      }
      await this.loadStudios()
    }
  }

  private scenesSortKey(): string {
    return this.sortField + ':' + this.sortDir
  }

  private perfSortKey(): string {
    return this.perfSortOption().sort + ':' + this.perfDir()
  }

  private studioSortKey(): string {
    return this.studioSortOption().sort + ':' + this.studioDir()
  }

  /** 该页签的数据是否还在新鲜期内（切页签时先查这个，命中就不发请求） */
  private tabFresh(idx: number): boolean {
    if (idx === 0) {
      return FavoritesCache.isFresh('scenes', this.sceneVersion, this.scenesSortKey(), FavoritesCache.TTL_MS)
    }
    if (idx === 1) {
      return FavoritesCache.isFresh('performers', this.sceneVersion, this.perfSortKey(), FavoritesCache.TTL_MS)
    }
    return FavoritesCache.isFresh('studios', this.sceneVersion, this.studioSortKey(), FavoritesCache.TTL_MS)
  }

  /**
   * 切页签：新鲜就直接用缓存；否则刷新该段。
   * 若刚好有别的页签的刷新在飞（inflight 被复用），等它结束后再补一次。
   */
  private onTabSelected(idx: number): void {
    if (this.tab === idx) {
      return
    }
    ScrollMemory.save(this.favKey(this.tab), this.scroller.currentOffset().yOffset)
    this.tab = idx
    this.refreshReason = 'tab'
    if (this.tabFresh(idx)) {
      console.info('[FavoritesPage] skip ' + this.tabName(idx) + ' reason=tab (fresh)')
    } else {
      this.refreshTabIfNeeded(idx)
    }
    setTimeout(() => {
      this.restoreFavoritesScroll()
    }, 80)
  }

  private async refreshTabIfNeeded(idx: number): Promise<void> {
    await this.refreshCurrent(false)
    // 第一次调用可能只是复用了别的页签的在飞请求；结束后再按当前页签判断一次
    if (this.tab === idx) {
      await this.refreshCurrent(false)
    }
  }

  private tabName(idx: number): string {
    if (idx === 1) {
      return 'performers'
    }
    if (idx === 2) {
      return 'studios'
    }
    return 'scenes'
  }

  /** 当前页签是否正在后台刷新（顶部细进度条用） */
  private currentTabLoading(): boolean {
    if (this.tab === 0) {
      return this.loading
    }
    if (this.tab === 1) {
      return this.perfLoading
    }
    return this.studioLoading
  }

  /** 当前页签是否已有可显示的数据（有数据时刷新只显示细进度条，不整页 Loading） */
  private currentTabHasData(): boolean {
    if (this.tab === 0) {
      return this.scenes.length > 0
    }
    if (this.tab === 1) {
      return this.performers.length > 0
    }
    return this.studios.length > 0
  }

  /** 静默刷新：只重拉「已经加载的那些页」，拉完原地替换，不清空、不回顶 */
  private async softRefreshScenes(): Promise<void> {
    if (this.loading) {
      return
    }
    this.loading = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const pages: number = this.page > 1 ? this.page - 1 : 1
      if (this.sortField === 'favorite_at') {
        // 服务端不能按 custom_fields 排序：按 updated_at 分页取（收藏动作会更新它），
        // 客户端再对「已加载集合」按 favorite_at 本地排序
        const serverDir: string = this.sortDir === 'ASC' ? 'ASC' : 'DESC'
        const out: Scene[] = []
        let fetched: number = 1
        let full: boolean = true
        for (let p = 1; p <= pages; p++) {
          console.info('[FavoritesPage] fetch scenes reason=' + this.refreshReason +
            ' sort=favorite_at/' + serverDir + ' page=' + p.toString() + '/' + pages.toString())
          const raw: SceneDto[] = await api.findFavoriteScenes(
            p, this.scenePageSize, 'updated_at', serverDir)
          const list: Scene[] = Scene.listFromDto(raw)
          for (let i = 0; i < list.length; i++) {
            out.push(list[i])
          }
          fetched = p
          full = list.length === this.scenePageSize
          if (!full) {
            break
          }
        }
        this.scenes = this.sortByFavoriteTime(out, this.sortDir)
        this.hasMore = full
        this.page = fetched + 1
      } else {
        const out: Scene[] = []
        let fetched: number = 1
        let full: boolean = true
        for (let p = 1; p <= pages; p++) {
          console.info('[FavoritesPage] fetch scenes reason=' + this.refreshReason +
            ' sort=' + this.sortField + '/' + this.sortDir +
            ' page=' + p.toString() + '/' + pages.toString())
          const raw: SceneDto[] = await api.findFavoriteScenes(
            p, this.scenePageSize, this.sortField, this.sortDir)
          const list: Scene[] = Scene.listFromDto(raw)
          for (let i = 0; i < list.length; i++) {
            out.push(list[i])
          }
          fetched = p
          full = list.length === this.scenePageSize
          if (!full) {
            break
          }
        }
        this.scenes = out
        this.hasMore = full
        this.page = fetched + 1
      }
      this.errorText = ''
      FavoritesCache.putScenes(this.scenes, this.sceneVersion, this.scenesSortKey())
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.loading = false
  }

  private async softRefreshPerformers(): Promise<void> {
    if (this.perfLoading) {
      return
    }
    this.perfLoading = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const pages: number = this.perfPage > 1 ? this.perfPage - 1 : 1
      const out: PerformerDto[] = []
      let fetched: number = 1
      let full: boolean = true
      for (let p = 1; p <= pages; p++) {
        console.info('[FavoritesPage] fetch performers reason=' + this.refreshReason +
          ' sort=' + this.perfSortOption().sort + '/' + this.perfDir() +
          ' page=' + p.toString() + '/' + pages.toString())
        const list: PerformerDto[] = await api.findFavoritePerformers(
          p, this.perfPageSize, this.perfSortOption().sort, this.perfDir())
        for (let i = 0; i < list.length; i++) {
          out.push(list[i])
        }
        fetched = p
        full = list.length === this.perfPageSize
        if (!full) {
          break
        }
      }
      this.performers = out
      this.perfHasMore = full
      this.perfPage = fetched + 1
      this.errorText = ''
      FavoritesCache.putPerformers(this.performers, this.sceneVersion, this.perfSortKey())
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.perfLoading = false
  }

  /** 下拉刷新当前页签：强制重拉，无视跳过条件 */
  private async pullRefresh(): Promise<void> {
    this.refreshReason = 'pull'
    await this.refreshCurrent(true)
    this.refreshing = false
  }

  /** 详情页改了收藏/标题后回到本页要跟着变 */
  @StorageProp('sceneVersion') @Watch('onScenesChanged') sceneVersion: number = 0

  onScenesChanged(): void {
    // 详情页改了评分/整理/写回/收藏会 bump 版本；这里静默替换，不能清空回顶
    this.refreshReason = 'version'
    this.refreshCurrent(false)
  }

  /** 重新拉当前页签（空态里点「刷新」用；不清空旧数据，由刷新原地替换） */
  private async reload(): Promise<void> {
    this.page = 1
    this.hasMore = true
    this.errorText = ''
    this.refreshReason = 'retry'
    await this.refreshCurrent(true)
  }

  private async load(): Promise<void> {
    if (this.loading || !this.hasMore) {
      return
    }
    this.loading = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      // 对齐 SJP：收藏 = 打了 FAVORITE 标签的短片（不再是 organized）
      if (this.sortField === 'favorite_at') {
        // 服务端按 updated_at 分页取，客户端对已加载集合按收藏时间本地排序
        const serverDir: string = this.sortDir === 'ASC' ? 'ASC' : 'DESC'
        console.info('[FavoritesPage] fetch scenes reason=page sort=favorite_at/' + serverDir +
          ' page=' + this.page.toString())
        const raw: SceneDto[] = await api.findFavoriteScenes(
          this.page, this.scenePageSize, 'updated_at', serverDir)
        const list: Scene[] = Scene.listFromDto(raw)
        const merged: Scene[] = this.scenes.slice()
        for (let i = 0; i < list.length; i++) {
          merged.push(list[i])
        }
        this.scenes = this.sortByFavoriteTime(merged, this.sortDir)
        this.hasMore = list.length === this.scenePageSize
        this.page = this.page + 1
      } else {
        console.info('[FavoritesPage] fetch scenes reason=page sort=' + this.sortField + '/' +
          this.sortDir + ' page=' + this.page.toString())
        const raw: SceneDto[] = await api.findFavoriteScenes(
          this.page, this.scenePageSize, this.sortField, this.sortDir)
        const list: Scene[] = Scene.listFromDto(raw)
        const merged: Scene[] = this.scenes.slice()
        for (let i = 0; i < list.length; i++) {
          merged.push(list[i])
        }
        this.scenes = merged
        this.hasMore = list.length === this.scenePageSize
        this.page = this.page + 1
      }
      FavoritesCache.putScenes(this.scenes, this.sceneVersion, this.scenesSortKey())
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.loading = false
  }

  /** 收藏时间（毫秒）：优先 custom_fields.favorite_at，老收藏退回 updated_at */
  private favTime(s: Scene): number {
    const src: string = s.favoriteAt.length > 0 ? s.favoriteAt : s.updatedAt
    // 形如 2026-11-16T14:30:00+08:00，手写解析，避免依赖引擎的字符串日期解析
    if (src.length < 19) {
      return 0
    }
    const y: number = Number.parseInt(src.substring(0, 4))
    const mo: number = Number.parseInt(src.substring(5, 7))
    const d: number = Number.parseInt(src.substring(8, 10))
    const h: number = Number.parseInt(src.substring(11, 13))
    const mi: number = Number.parseInt(src.substring(14, 16))
    const se: number = Number.parseInt(src.substring(17, 19))
    let offMin: number = 0
    const tail: string = src.substring(19)
    if (tail.indexOf('Z') < 0 && tail.length >= 5) {
      const oh: number = Number.parseInt(tail.substring(1, 3))
      const om: number = Number.parseInt(tail.substring(4, 6))
      const sign: number = tail.substring(0, 1) === '-' ? -1 : 1
      offMin = sign * (oh * 60 + om)
    }
    return Date.UTC(y, mo - 1, d, h, mi, se) - offMin * 60000
  }

  private sortByFavoriteTime(list: Scene[], dir: string): Scene[] {
    const out: Scene[] = list.slice()
    out.sort((a: Scene, b: Scene): number => {
      const ta: number = this.favTime(a)
      const tb: number = this.favTime(b)
      if (ta === tb) {
        const ia: number = Number.parseInt(a.id)
        const ib: number = Number.parseInt(b.id)
        return dir === 'ASC' ? ia - ib : ib - ia
      }
      return dir === 'ASC' ? ta - tb : tb - ta
    })
    return out
  }

  /** 演员页签当前排序项 */
  private perfSortOption(): SortOption {
    return PERFORMER_SORTS[this.perfSortIndex]
  }

  /** 演员页签当前生效方向（未手动切换过就跟随选项默认值） */
  private perfDir(): string {
    if (this.perfSortDir.length > 0) {
      return this.perfSortDir
    }
    return this.perfSortOption().dir
  }

  private async loadPerformers(): Promise<void> {
    if (this.perfLoading || !this.perfHasMore) {
      return
    }
    this.perfLoading = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      // 服务端默认 name ASC：必须把当前排序项与方向显式传下去，否则看起来「没有排序」
      console.info('[FavoritesPage] fetch performers reason=page sort=' +
        this.perfSortOption().sort + '/' + this.perfDir() + ' page=' + this.perfPage.toString())
      const list: PerformerDto[] = await api.findFavoritePerformers(
        this.perfPage, this.perfPageSize, this.perfSortOption().sort, this.perfDir())
      const merged: PerformerDto[] = this.performers.slice()
      for (let i = 0; i < list.length; i++) {
        merged.push(list[i])
      }
      this.performers = merged
      this.perfHasMore = list.length === this.perfPageSize
      this.perfPage = this.perfPage + 1
      FavoritesCache.putPerformers(this.performers, this.sceneVersion, this.perfSortKey())
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.perfLoading = false
  }
  /**
   * 收藏的工作室（studio_filter.favorite）。
   * 工作室数量有限，一次取 200 条；排序交给服务端，按当前选项传 sort/dir
   * （默认「短片数 DESC」，即按作品数排行）。
   */
  private studioSortOption(): SortOption {
    return STUDIO_SORTS[this.studioSortIndex]
  }

  private studioDir(): string {
    if (this.studioSortDir.length > 0) {
      return this.studioSortDir
    }
    return this.studioSortOption().dir
  }

  private async loadStudios(): Promise<void> {
    if (this.studioLoading) {
      return
    }
    this.studioLoading = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      console.info('[FavoritesPage] fetch studios reason=' + this.refreshReason +
        ' sort=' + this.studioSortOption().sort + '/' + this.studioDir())
      this.studios = await api.findFavoriteStudios(
        1, 200, this.studioSortOption().sort, this.studioDir())
      this.studioLoaded = true
      this.errorText = ''
      FavoritesCache.putStudios(this.studios, this.sceneVersion, this.studioSortKey())
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.studioLoading = false
  }

  /** 按当前排序项与方向重载（排序变了：回到第一页，force 忽略缓存） */
  private applySort(): void {
    const so: SortOption = SCENE_FAV_SORTS[this.sortIndex]
    this.sortField = so.sort
    if (this.sortDir.length === 0) {
      this.sortDir = so.dir
    }
    this.sortLabel = so.label
    this.page = 1
    this.hasMore = true
    this.refreshReason = 'sort'
    this.refreshCurrent(true)
  }

  private setSort(field: string, dir: string, label: string): void {
    this.sortField = field
    this.sortDir = dir
    this.sortLabel = label
    this.page = 1
    this.hasMore = true
    this.refreshReason = 'sort'
    this.refreshCurrent(true)
  }

  /** 演员页签换排序字段：清掉方向覆盖回到选项默认，再从第一页重拉 */
  private applyPerfSort(idx: number): void {
    this.perfSortIndex = idx
    this.perfSortDir = ''
    this.perfPage = 1
    this.perfHasMore = true
    this.refreshReason = 'sort'
    this.refreshCurrent(true)
  }

  /** 演员页签切方向 */
  private setPerfDir(d: string): void {
    this.perfSortDir = d
    this.perfPage = 1
    this.perfHasMore = true
    this.refreshReason = 'sort'
    this.refreshCurrent(true)
  }

  /** 工作室页签换排序字段 */
  private applyStudioSort(idx: number): void {
    this.studioSortIndex = idx
    this.studioSortDir = ''
    this.refreshReason = 'sort'
    this.refreshCurrent(true)
  }

  /** 工作室页签切方向 */
  private setStudioDir(d: string): void {
    this.studioSortDir = d
    this.refreshReason = 'sort'
    this.refreshCurrent(true)
  }

  /* ---------------- 卡片辅助 ---------------- */

  private durText(d: number): string {
    const t: number = Math.floor(d)
    if (t <= 0) {
      return ''
    }
    const h: number = Math.floor(t / 3600)
    const m: number = Math.floor((t % 3600) / 60)
    const s: number = t % 60
    const ss: string = s < 10 ? '0' + s.toString() : s.toString()
    if (h > 0) {
      const mm: string = m < 10 ? '0' + m.toString() : m.toString()
      return h.toString() + ':' + mm + ':' + ss
    }
    return m.toString() + ':' + ss
  }

  private resText(h: number): string {
    if (h >= 2000) {
      return '4K'
    }
    if (h >= 1000) {
      return '1080P'
    }
    if (h >= 700) {
      return '720P'
    }
    return ''
  }

  private heightOf(s: Scene): number {
    if (s.files.length > 0) {
      return s.files[0].height
    }
    return 0
  }

  private artistText(s: Scene): string {
    const parts: string[] = []
    if (s.studioNames.length === 0) {
      parts.push('未知工作室')
    }
    for (let i = 0; i < s.studioNames.length; i++) {
      parts.push(s.studioNames[i])
    }
    for (let i = 0; i < s.performerNames.length; i++) {
      parts.push(s.performerNames[i])
    }
    return parts.join(' · ')
  }

  @Builder
  badge(txt: string, color: string) {
    Text(txt)
      .fontSize(10)
      .fontColor(Color.White)
      .backgroundColor(color)
      .borderRadius(RADIUS_XS)
      .padding({ left: 5, right: 5, top: 2, bottom: 2 })
  }

  @Builder
  sceneCard(s: Scene) {
    Pressable({
      onTap: () => {
        router.pushUrl({ url: 'pages/SceneDetailPage', params: { 'id': s.id } })
      },
      pressScale: 0.96,
      pressOpacity: 0.8
    }) {
    Column() {
      // 封面（16:9）
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          AuthImage({ rawPath: s.poster })
        }
        .width('100%')
        .aspectRatio(16 / 9)
        .clip(true)

        Column() {
          if (this.resText(this.heightOf(s)).length > 0) {
            this.badge(this.resText(this.heightOf(s)), '#FF0A59F7')
          }
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 6, top: 6 })

        if (true) {
          SymbolGlyph($r('sys.symbol.star_fill'))
            .fontSize(14)
            .fontColor(['#FFFFB700'])
            .backgroundColor('#80000000')
            .borderRadius(RADIUS_S)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .position({ right: 6, top: 6 })
        }

        if (this.durText(s.duration).length > 0) {
          Text(this.durText(s.duration))
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('#9E000000')
            .borderRadius(RADIUS_XS)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .position({ right: 6, bottom: 6 })
        }

        if (s.hasCaption) {
          Text('字幕')
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('#9E000000')
            .borderRadius(RADIUS_XS)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .position({ left: 6, bottom: 6 })
        }
      }
      .width('100%')

      // 文字区
      Column() {
        Text(s.title.length === 0 ? '（无标题）' : s.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(17)
          .width('100%')
          .height(34)

        Row() {
          Text(this.artistText(s))
            .fontSize(12)
            .fontColor(this.theme.textSecondary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          if (s.rating100 > 0) {
            SymbolGlyph($r('sys.symbol.star_fill'))
              .fontSize(11)
              .fontColor(['#FFFFB700'])
            Text((s.rating100 / 20).toFixed(1))
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
              .margin({ left: 1 })
          }
          if (s.tagNames.length > 0) {
            SymbolGlyph($r('sys.symbol.label'))
              .fontSize(11)
              .fontColor([this.theme.textSecondary])
              .margin({ left: 6 })
            Text(s.tagNames.length.toString())
              .fontSize(10)
              .fontColor(this.theme.textSecondary)
              .margin({ left: 1 })
          }
        }
        .width('100%')
        .height(18)
        .margin({ top: 4 })
      }
      .width('100%')
      .padding({ left: GAP_M, right: GAP_M, top: 8, bottom: 10 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(this.theme.cardBg)
    .borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .shadow({ radius: 14, color: this.theme.cardShadow })
    .backgroundEffect({ radius: 24, saturation: 1.35 })
    .clip(true)
    }
  }

  @Builder
  performerCard(p: PerformerDto) {
    Pressable({
      onTap: () => {
        if (p.id !== undefined) {
          router.pushUrl({ url: 'pages/PerformerDetailPage', params: { 'id': p.id } })
        }
      },
      pressScale: 0.96,
      pressOpacity: 0.8
    }) {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          AuthImage({ rawPath: p.image_path === undefined ? '' : p.image_path })
        }
        .width('100%')
        .aspectRatio(1)
        .clip(true)

        if (p.favorite === true) {
          SymbolGlyph($r('sys.symbol.star_fill'))
            .fontSize(14)
            .fontColor(['#FFFFB700'])
            .backgroundColor('#80000000')
            .borderRadius(RADIUS_S)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .margin({ right: 6, top: 6 })
        }
      }
      .width('100%')

      Column() {
        Text(p.name === undefined ? '（未命名）' : p.name)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Row() {
          Text('作品 ' + (p.scene_count === undefined ? 0 : p.scene_count).toString())
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .layoutWeight(1)
          if (p.rating100 !== undefined && p.rating100 > 0) {
            SymbolGlyph($r('sys.symbol.star_fill'))
              .fontSize(10)
              .fontColor(['#FFFFB700'])
            Text((p.rating100 / 20).toFixed(1))
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .margin({ left: 1 })
          }
        }
        .width('100%')
        .height(16)
        .margin({ top: 2 })
      }
      .width('100%')
      .padding({ left: GAP_M, right: GAP_M, top: 8, bottom: 10 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(this.theme.cardBg)
    .borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .shadow({ radius: 14, color: this.theme.cardShadow })
    .backgroundEffect({ radius: 24, saturation: 1.35 })
    .clip(true)
    }
  }

  @Builder
  studioCard(s: StudioDto) {
    Pressable({
      onTap: () => {
        if (s.id !== undefined) {
          router.pushUrl({ url: 'pages/StudioDetailPage', params: { 'id': s.id } })
        }
      },
      pressScale: 0.96,
      pressOpacity: 0.8
    }) {
    Column() {
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          AuthImage({ rawPath: s.image_path === undefined ? '' : s.image_path })
        }
        .width('100%')
        .aspectRatio(16 / 9)
        .clip(true)

        Text((s.scene_count === undefined ? 0 : s.scene_count).toString() + ' 部')
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor('#9E000000')
          .borderRadius(RADIUS_XS)
          .padding({ left: 5, right: 5, top: 2, bottom: 2 })
          .position({ right: 6, bottom: 6 })
      }
      .width('100%')

      Column() {
        Text(s.name === undefined || s.name.length === 0 ? '（未命名）' : s.name)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(17)
          .height(34)
          .width('100%')
        Row() {
          Text((s.scene_count === undefined ? 0 : s.scene_count).toString() + ' 部作品')
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .layoutWeight(1)
          if (s.rating100 !== undefined && s.rating100 > 0) {
            SymbolGlyph($r('sys.symbol.star_fill'))
              .fontSize(10)
              .fontColor(['#FFFFB700'])
            Text((s.rating100 / 20).toFixed(1))
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .margin({ left: 1 })
          }
        }
        .width('100%')
        .height(16)
        .margin({ top: 2 })
      }
      .width('100%')
      .padding({ left: GAP_M, right: GAP_M, top: 8, bottom: 10 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(this.theme.cardBg)
    .borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .shadow({ radius: 14, color: this.theme.cardShadow })
    .backgroundEffect({ radius: 24, saturation: 1.35 })
    .clip(true)
    }
  }
  @Builder
  tabChip(idx: number, label: string) {
    Pressable({
      onTap: () => {
        // 新鲜就用缓存直接显示；不新鲜才对这一页签发请求（不再每次切页签都重拉）
        this.onTabSelected(idx)
      },
      haptic: true
    }) {
      Text(label)
        .fontSize(14)
        .fontColor(this.tab === idx ? Color.White : this.theme.textSecondary)
        .backgroundColor(this.tab === idx ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .padding({ left: GAP_M, right: GAP_M, top: 7, bottom: 7 })
    }
  }

  @Builder
  sortMenu() {
    Menu() {
      MenuItem({ content: '最新添加' }).onClick(() => {
        this.setSort('date', 'DESC', '最新')
      })
      MenuItem({ content: '最早添加' }).onClick(() => {
        this.setSort('date', 'ASC', '最早')
      })
      MenuItem({ content: '评分最高' }).onClick(() => {
        this.setSort('rating', 'DESC', '评分')
      })
      MenuItem({ content: '标题' }).onClick(() => {
        this.setSort('title', 'ASC', '标题')
      })
      MenuItem({ content: '时长' }).onClick(() => {
        this.setSort('duration', 'DESC', '时长')
      })
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
    Column() {
      GlassNavBar({
        title: L10n.translate('收藏'),
        subtitle: this.tab === 0 ? ('共 ' + this.scenes.length.toString() + ' 部') : '',
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      // 后台静默刷新：有旧数据时只在导航栏下方显示一条细进度条，不整页 Loading
      if (this.currentTabLoading() && this.currentTabHasData()) {
        Progress({ value: 35, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(this.theme.brandColor)
          .backgroundColor('#00000000')
      }

      // 页签 + 排序
      Row() {
        this.tabChip(0, L10n.translate('短片'))
        Blank().width(8)
        this.tabChip(1, L10n.translate('演员'))
        Blank().width(8)
        this.tabChip(2, L10n.translate('工作室'))
        Blank()
        if (this.tab === 0) {
          SortBar({
            options: SCENE_FAV_SORTS,
            index: this.sortIndex,
            dirOverride: this.sortDir,
            theme: this.theme,
            onIndexChange: (idx: number) => {
              this.sortIndex = idx
              this.sortDir = ''
              this.applySort()
            },
            onDirChange: (d: string) => {
              this.sortDir = d
              this.applySort()
            }
          })
        } else if (this.tab === 1) {
          SortBar({
            options: PERFORMER_SORTS,
            index: this.perfSortIndex,
            dirOverride: this.perfSortDir,
            theme: this.theme,
            onIndexChange: (idx: number) => {
              this.applyPerfSort(idx)
            },
            onDirChange: (d: string) => {
              this.setPerfDir(d)
            }
          })
        } else {
          SortBar({
            options: STUDIO_SORTS,
            index: this.studioSortIndex,
            dirOverride: this.studioSortDir,
            theme: this.theme,
            onIndexChange: (idx: number) => {
              this.applyStudioSort(idx)
            },
            onDirChange: (d: string) => {
              this.setStudioDir(d)
            }
          })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 10, bottom: 6 })

      if (this.tab === 0) {
        if (!this.loading && this.scenes.length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.star'))
              .fontSize(34)
              .fontColor([this.theme.textSecondary])
            Text(this.errorText.length > 0 ? this.errorText : L10n.translate('没有收藏'))
              .fontSize(13)
              .fontColor(this.errorText.length > 0 ? '#FFE84026' : this.theme.textSecondary)
              .margin({ top: GAP_M })
            Button(L10n.translate('刷新'))
              .height(34)
              .fontSize(13)
              .backgroundColor(this.theme.brandColor)
              .fontColor(Color.White)
              .borderRadius(RADIUS_CHIP)
              .margin({ top: 12 })
              .onClick(() => {
                tapFeedback()
                this.reload()
              })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          Refresh({ refreshing: $$this.refreshing, promptText: '下拉刷新收藏' }) {
          Grid(this.scroller) {
            ForEach(this.scenes, (s: Scene) => {
              GridItem() {
                this.sceneCard(s)
              }
            }, (s: Scene) => s.id)

            if (this.loading || this.hasMore) {
              GridItem() {
                Row() {
                  LoadingProgress().width(22).height(22)
                  Text('加载中…').fontSize(12).fontColor(this.theme.textSecondary).margin({ left: 6 })
                }
                .justifyContent(FlexAlign.Center)
                .width('100%')
                .height(44)
              }
              .columnStart(0)
              .columnEnd(1)
            }
          }
          .columnsTemplate(columnsTemplate(layoutFor(this.winW).columns))
          .columnsGap(layoutFor(this.winW).gap)
          .rowsGap(layoutFor(this.winW).gap + 2)
          .width('100%')
          .height('100%')
          .padding({
            left: layoutFor(this.winW).pagePadding,
            right: layoutFor(this.winW).pagePadding,
            top: 6,
            bottom: 96
          })
          .onReachEnd(() => {
            this.load()
          })
          .onScrollStop(() => {
            ScrollMemory.save('favScenes', this.scroller.currentOffset().yOffset)
          })
          }
          .layoutWeight(1)
          .width('100%')
          .onRefreshing(() => {
            this.pullRefresh()
          })
        }
      } else if (this.tab === 1) {
        // 收藏的演员
        if (!this.perfLoading && this.performers.length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.person'))
              .fontSize(34)
              .fontColor([this.theme.textSecondary])
            Text(L10n.translate('没有演员'))
              .fontSize(13)
              .fontColor(this.theme.textSecondary)
              .margin({ top: GAP_M })
            Text('在演员详情页点右上角星标即可收藏')
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .margin({ top: GAP_S })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          Grid(this.scroller) {
            ForEach(this.performers, (p: PerformerDto) => {
              GridItem() {
                this.performerCard(p)
              }
            }, (p: PerformerDto) => p.id === undefined ? '' : p.id)

            if (this.perfLoading || this.perfHasMore) {
              GridItem() {
                Row() {
                  LoadingProgress().width(22).height(22)
                  Text('加载中…').fontSize(12).fontColor(this.theme.textSecondary).margin({ left: 6 })
                }
                .justifyContent(FlexAlign.Center)
                .width('100%')
                .height(44)
              }
              .columnStart(0)
              .columnEnd(1)
            }
          }
          .columnsTemplate(columnsTemplate(layoutFor(this.winW).columns))
          .columnsGap(layoutFor(this.winW).gap)
          .rowsGap(layoutFor(this.winW).gap + 2)
          .width('100%')
          .layoutWeight(1)
          .padding({
            left: layoutFor(this.winW).pagePadding,
            right: layoutFor(this.winW).pagePadding,
            top: 6,
            bottom: 96
          })
          .onReachEnd(() => {
            this.loadPerformers()
          })
          .onScrollStop(() => {
            ScrollMemory.save('favPerformers', this.scroller.currentOffset().yOffset)
          })
        }
      } else {
        // 工作室（按作品数排行）
        if (!this.studioLoading && this.studios.length === 0) {
          Column() {
            SymbolGlyph($r('sys.symbol.house'))
              .fontSize(34)
              .fontColor([this.theme.textSecondary])
            Text(this.errorText.length > 0
              ? this.errorText
              : (this.studioLoaded ? L10n.translate('没有工作室') : L10n.translate('加载中…')))
              .fontSize(13)
              .fontColor(this.errorText.length > 0 ? '#FFE84026' : this.theme.textSecondary)
              .margin({ top: GAP_M })
            Button(L10n.translate('刷新'))
              .height(34)
              .fontSize(13)
              .backgroundColor(this.theme.brandColor)
              .fontColor(Color.White)
              .borderRadius(RADIUS_CHIP)
              .margin({ top: 12 })
              .onClick(() => {
                tapFeedback()
                this.refreshReason = 'retry'
                this.refreshCurrent(true)
              })
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        } else {
          Grid(this.scroller) {
            ForEach(this.studios, (s: StudioDto) => {
              GridItem() {
                this.studioCard(s)
              }
            }, (s: StudioDto) => s.id === undefined ? '' : s.id)

            if (this.studioLoading) {
              GridItem() {
                Row() {
                  LoadingProgress().width(22).height(22)
                  Text('加载中…').fontSize(12).fontColor(this.theme.textSecondary).margin({ left: 6 })
                }
                .justifyContent(FlexAlign.Center)
                .width('100%')
                .height(44)
              }
              .columnStart(0)
              .columnEnd(1)
            }
          }
          .columnsTemplate(columnsTemplate(layoutFor(this.winW).columns))
          .columnsGap(layoutFor(this.winW).gap)
          .rowsGap(layoutFor(this.winW).gap + 2)
          .width('100%')
          .layoutWeight(1)
          .padding({
            left: layoutFor(this.winW).pagePadding,
            right: layoutFor(this.winW).pagePadding,
            top: 6,
            bottom: 96
          })
          .onScrollStop(() => {
            ScrollMemory.save('favStudios', this.scroller.currentOffset().yOffset)
          })
        }
      }

    }
    .width('100%').height('100%')
    .linearGradient({
      angle: 160,
      colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      GlassDock({ current: 2, isRoot: false, theme: this.theme })
    }
  }
}