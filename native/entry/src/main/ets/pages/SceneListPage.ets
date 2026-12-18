/**
 * StashSift — 短片列表（对齐原版 UI：工具行 + 搜索行 + 双列封面网格）
 */
import { router } from '@kit.ArkUI'
import { common } from '@kit.AbilityKit'
import { StashApi, ScenePage } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Scene, SceneFile } from '../models/Models'
import { AuthImage } from '../components/AuthImage'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassDock } from '../components/GlassDock'
import { BatchEditSheet } from '../components/BatchEditSheet'
import { Exporter, ExportSaveResult } from '../common/Exporter'
import { GlassStyle, GlassTheme, GLASS_THEME_LIGHT, GLASS_THEME_DARK, GlassBackdrop, currentGlassTheme, currentBackdrop, buildMaterial, HMS_ERROR } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import {
  L10N_KEY_SORT_DATE_ADDED,
  L10N_KEY_SORT_DATE,
  L10N_KEY_SORT_TITLE,
  L10N_KEY_SORT_RATING,
  L10N_KEY_SORT_DURATION
} from '../common/L10nKeys'
import { bumpScenes, scenesVersion } from '../common/DataVersion'
import { SceneFilterState } from '../models/SceneFilter'
import { SceneHealthDef, sceneHealthDef, sceneHealthFilterJson } from '../models/SceneHealth'
import { LayoutSpec, layoutFor, columnsTemplate, RADIUS_XS, RADIUS_S, RADIUS_CHIP, RADIUS_CARD, PAD_PAGE, GAP_S, GAP_M, DOCK_H, DOCK_MARGIN, RADIUS_DOCK } from '../common/Responsive'
import { BatchQueue, BatchJob } from '../common/BatchQueue'
import { SceneGroupRow } from '../models/Models'
import { ScrollMemory } from '../common/ScrollMemory'
import { ListCache } from '../common/ListCache'
import { RefreshBar } from '../components/RefreshBar'
import { PickItem, loadOptions } from '../common/OptionCache'
import { tapFeedback } from '../common/Haptics'
import { Pressable } from '../components/Pressable'

class SortOption {
  label: string = ''
  field: string = ''
  dir: string = 'DESC'

  constructor(label: string, field: string, dir: string) {
    this.label = label
    this.field = field
    this.dir = dir
  }
}

class BatchOption {
  id: string = ''
  name: string = ''

  constructor(id: string, name: string) {
    this.id = id
    this.name = name
  }
}

@Entry
@Component
struct SceneListPage {
  @State scenes: Scene[] = []
  @State loading: boolean = false
  @State hasMore: boolean = true
  @State keyword: string = ''
  @State searchMode: boolean = false
  @State sortIndex: number = 0
  @State sortDir: string = 'DESC'
  @State sortMenuOpen: boolean = false
  @State onlyOrganized: boolean = false
  @State errorText: string = ''
  /** 从资料库「待整理」卡片进入时的预置条件；空串 = 无 */
  @State healthKey: string = ''
  /** 当前条件下的命中总数（-1 = 还没拿到） */
  @State totalCount: number = -1
  @State selectMode: boolean = false
  @State selected: string[] = []
  @State busy: boolean = false
  @StorageProp('batchActive') batchActive: number = 0
  @StorageProp('batchVersion') batchVersion: number = 0
  @State panel: string = ''
  /** 批量编辑面板：'rate' 评分 / 'organize' 整理状态 */
  @State editMode: string = ''
  /** 批量删除确认浮层 */
  @State deleteOpen: boolean = false
  /** 删除时是否连磁盘文件一起删（默认关闭） */
  @State deleteFiles: boolean = false
  /** 删文件时必须手输的确认词 */
  @State typedConfirm: string = ''
  /** 删除失败原因（显示在确认浮层里，避免被遮罩挡住看不到） */
  @State deleteError: string = ''
  @State optItems: BatchOption[] = []
  @State optPicked: string[] = []
  @State optLoading: boolean = false
  @State optQuery: string = ''
  @State toast: string = ''
  /** 下拉刷新中（Refresh 双向绑定） */
  @State pullRefreshing: boolean = false
  /** 后台静默刷新中（顶部细进度条） */
  @State refreshing: boolean = false
  /** FAVORITE 标签 id（收藏 = 带这个标签） */
  private favTagId: string = ''
  @StorageProp('filterVersion') filterVersion: number = 0
  @StorageProp('winWidthVp') winW: number = 360
  private lastFilterVersion: number = 0
  private page: number = 1
  /** 统一的刷新入口：同一时刻只允许一个刷新在飞，避免并发重复请求 */
  private inflight: Promise<void> | null = null
  /** 在途期间又收到「排序 / 搜索 / 筛选变了，回第一页重拉」的请求 */
  private reloadQueued: boolean = false
  /** 在途期间又收到普通刷新请求（版本变化 / 下拉 / 重试） */
  private refreshQueued: boolean = false
  /** 滚动位置记忆（底部导航切页会销毁重建） */
  private scroller: Scroller = new Scroller()
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0
  private sorts: SortOption[] = [
    new SortOption(L10N_KEY_SORT_DATE_ADDED, 'created_at', 'DESC'),
    new SortOption(L10N_KEY_SORT_DATE, 'date', 'DESC'),
    new SortOption(L10N_KEY_SORT_TITLE, 'title', 'ASC'),
    new SortOption(L10N_KEY_SORT_RATING, 'rating', 'DESC'),
    new SortOption(L10N_KEY_SORT_DURATION, 'duration', 'DESC')
  ]

  /** 从全局搜索「查看全部」进入时带 keyword */
  private applyRouteKeyword(): void {
    const raw: Record<string, Object> | undefined = router.getParams() as Record<string, Object> | undefined
    if (raw === undefined) {
      return
    }
    const v: Object | undefined = raw['keyword']
    if (v === undefined || v === null) {
      return
    }
    const kw: string = v as string
    if (kw.length > 0) {
      this.keyword = kw
      this.searchMode = true
    }
  }

  aboutToAppear(): void {
    this.applyRouteKeyword();
    this.applyRouteHealth();
    this.lastFilterVersion = this.filterVersion
    // 待整理条件必须拿到服务端总数，跳过缓存直接拉；普通进入仍走缓存秒开
    if (this.healthKey.length === 0) {
      this.hydrateFromCache()
    }
    ScrollMemory.restore(this.scroller, 'sceneList')
    this.refreshCurrent(this.healthKey.length > 0)
  }

  /** 从资料库「待整理」进入时带 health 参数（复用同一路由，不新增页面） */
  private applyRouteHealth(): void {
    const raw: Record<string, Object> | undefined = router.getParams() as Record<string, Object> | undefined
    if (raw === undefined) {
      return
    }
    const v: Object | undefined = raw['health']
    if (v === undefined || v === null) {
      return
    }
    const key: string = v as string
    if (sceneHealthDef(key) !== null) {
      this.healthKey = key
    }
  }

  /** 待整理条件的中文名 */
  private healthLabel(): string {
    const d: SceneHealthDef | null = sceneHealthDef(this.healthKey)
    return d === null ? this.healthKey : d.label
  }

  /** 待整理条件 + 常规筛选合并后的 scene_filter；计数与列表共用同一份 */
  private sfJson(): string {
    const base: string = SceneFilterState.instance.toJson()
    if (this.healthKey.length === 0) {
      return base
    }
    const h: string = sceneHealthFilterJson(this.healthKey)
    const inner: string = h.substring(1, h.length - 1)
    if (inner.length === 0) {
      return base
    }
    if (base.length <= 2) {
      return h
    }
    return '{' + inner + ',' + base.substring(1)
  }

  /** 用进程内缓存恢复列表与分页位置（缓存里没有就保持空，首屏再转圈） */
  private hydrateFromCache(): void {
    if (ListCache.scenesLoaded) {
      this.scenes = ListCache.scenes.slice()
      if (this.scenes.length > 0) {
        this.page = Math.ceil(this.scenes.length / 24) + 1
        this.hasMore = this.scenes.length % 24 === 0
      }
    }
  }

  /** 当前排序 / 搜索 / 筛选签名：缓存新鲜度判断用 */
  private scenesSortKey(): string {
    const so: SortOption = this.sorts[this.sortIndex]
    return so.field + ':' + this.sortDir + ':' + this.keyword.trim() + ':' +
      this.sfJson()
  }

  /* ---------------- 统一刷新入口 ---------------- */

  /** 所有刷新触发点都走这里：同一时刻只跑一个，避免并发重复请求 */
  private async refreshCurrent(force: boolean): Promise<void> {
    if (this.inflight !== null || this.loading) {
      // 在途期间收到刷新请求：记一笔，等当前请求结束再用最新参数补跑
      this.refreshQueued = true
      if (this.inflight !== null) {
        return this.inflight
      }
      return
    }
    const p: Promise<void> = this.doRefresh(force)
    this.inflight = p
    try {
      await p
    } finally {
      this.inflight = null
      this.runQueuedRefresh()
    }
  }

  /** 处理在途期间排队的刷新：排序类请求优先，回第一页整体替换 */
  private runQueuedRefresh(): void {
    if (this.reloadQueued) {
      this.reloadQueued = false
      this.refreshQueued = false
      this.page = 1
      this.hasMore = true
      this.refreshCurrent(true)
      return
    }
    if (this.refreshQueued) {
      this.refreshQueued = false
      this.refreshCurrent(true)
    }
  }

  /** force=false 时命中新鲜缓存就直接跳过（完全不发请求） */
  private async doRefresh(force: boolean): Promise<void> {
    if (!force &&
      ListCache.isFresh('scenes', this.sceneVersion, this.scenesSortKey(), ListCache.TTL_MS)) {
      console.info('[SceneListPage] skip reason=fresh')
      return
    }
    this.refreshing = true
    try {
      await this.softRefresh()
    } finally {
      this.refreshing = false
    }
  }

  @StorageProp('sceneVersion') @Watch('onScenesChanged') sceneVersion: number = 0

  onScenesChanged(): void {
    // 评分/整理/刮削写回都会 bump 版本：静默替换已加载的页，不清空，网格才不会回顶
    this.refreshCurrent(false)
  }

  /** 只重拉「已经加载的那些页」，拉完原地替换 —— 保住滚动位置 */
  private async softRefresh(): Promise<void> {
    if (this.loading) {
      return
    }
    this.loading = true
    const version: number = this.sceneVersion
    const sortKey: string = this.scenesSortKey()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      if (this.favTagId.length === 0) {
        this.favTagId = await api.favoriteTagId()
      }
      const so: SortOption = this.sorts[this.sortIndex]
      const pages: number = this.page > 1 ? this.page - 1 : 1
      const out: Scene[] = []
      let fetched: number = 1
      let full: boolean = true
      for (let p = 1; p <= pages; p++) {
        const pg: ScenePage = await api.findScenesFilteredCounted(
          p, 24, this.keyword.trim(), so.field, this.sortDir, this.sfJson())
        const list: Scene[] = Scene.listFromDto(pg.scenes)
        if (p === 1) {
          this.totalCount = pg.count
        }
        for (let i = 0; i < list.length; i++) {
          out.push(list[i])
        }
        fetched = p
        full = list.length === 24
        if (!full) {
          break
        }
      }
      this.scenes = out
      this.hasMore = full
      this.page = fetched + 1
      this.errorText = ''
      ListCache.putScenes(this.scenes, version, sortKey)
    } catch (e) {
      this.errorText = (e as Error).message
      console.error('[SceneListPage] softRefresh ' + this.errorText)
    }
    this.loading = false
  }

  onPageShow(): void {
    // 外观切换后返回本页要立即跟随
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
    if (this.filterVersion !== this.lastFilterVersion) {
      this.lastFilterVersion = this.filterVersion
      this.reload()
    }
  }

  /** 排序 / 搜索 / 筛选 / 重试：回到第一页强制重拉；列表不清空，等新数据回来整体替换 */
  private async reload(): Promise<void> {
    this.page = 1
    this.hasMore = true
    this.errorText = ''
    if (this.inflight !== null || this.loading) {
      this.reloadQueued = true
      return
    }
    await this.refreshCurrent(true)
  }

  /** 下拉刷新：强制重拉已加载的页（旧列表保留到数据回来） */
  private async pullRefresh(): Promise<void> {
    console.info('[SceneListPage] pullRefresh fired, loading=' + this.loading.toString())
    this.toast = '已刷新'
    await this.refreshCurrent(true)
    this.pullRefreshing = false
  }

  private async load(): Promise<void> {
    if (this.loading || this.refreshing || !this.hasMore) {
      return
    }
    this.loading = true
    const version: number = this.sceneVersion
    const sortKey: string = this.scenesSortKey()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      if (this.favTagId.length === 0) {
        this.favTagId = await api.favoriteTagId()
      }
      const so: SortOption = this.sorts[this.sortIndex]
      const pg: ScenePage = await api.findScenesFilteredCounted(
        this.page, 24, this.keyword.trim(), so.field, this.sortDir, this.sfJson())
      const list: Scene[] = Scene.listFromDto(pg.scenes)
      if (this.page === 1) {
        this.totalCount = pg.count
      }
      const merged: Scene[] = this.scenes.slice()
      for (let i = 0; i < list.length; i++) {
        merged.push(list[i])
      }
      this.scenes = merged
      this.hasMore = list.length === 24
      this.page = this.page + 1
      ListCache.putScenes(this.scenes, version, sortKey)
    } catch (e) {
      this.errorText = (e as Error).message
      console.error('[SceneListPage] ' + this.errorText)
    }
    this.loading = false
    this.runQueuedRefresh()
  }

private sortMenu(): MenuElement[] {
    const items: MenuElement[] = []
    for (let i = 0; i < this.sorts.length; i++) {
      const idx: number = i
      const label: string = L10n.translate(this.sorts[i].label)
      items.push({
        value: label,
        action: () => {
          this.sortIndex = idx
          this.reload()
        }
      })
    }
    return items
  }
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

  /** 工作室 · 演员；没有工作室时用占位符，保证每张卡片行高与结构一致 */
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
  badge(text: string, bg: string) {
    Text(text)
      .fontSize(10)
      .fontColor(Color.White)
      .backgroundColor(bg)
      .borderRadius(RADIUS_XS)
      .padding({ left: 5, right: 5, top: 2, bottom: 2 })
  }

  @Builder
  sceneCard(s: Scene) {
    Pressable({
      onTap: () => {
        if (this.selectMode) {
          this.toggleSelect(s.id)
        } else {
          router.pushUrl({ url: 'pages/SceneDetailPage', params: { 'id': s.id } })
        }
      },
      pressScale: 0.96,
      pressOpacity: 0.8
    }) {
    Column() {
      // 封面区（16:9）
      Stack({ alignContent: Alignment.TopStart }) {
        Column() {
          AuthImage({ rawPath: s.poster })
        }
        .width('100%')
        .aspectRatio(16 / 9)
        .clip(true)

        // 左上：分辨率
        Column() {
          if (this.resText(this.heightOf(s)).length > 0) {
            this.badge(this.resText(this.heightOf(s)), '#FF0A59F7')
          }
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 6, top: 6 })
        // 右上：已收藏星标（收藏 = FAVORITE 标签，与 SJP 一致）
        if (this.isFavScene(s)) {
          SymbolGlyph($r('sys.symbol.star_fill'))
            .fontSize(14)
            .fontColor(['#FFFFB700'])
            .backgroundColor('#80000000')
            .borderRadius(RADIUS_S)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .position({ right: 6, top: 6 })
        }
        // 右下：时长
        if (this.durText(s.duration).length > 0) {
          Text(this.durText(s.duration))
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('#9E000000')
            .borderRadius(RADIUS_XS)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .position({ right: 6, bottom: 6 })
        }
        // 左下：字幕（与右下角时长同底对齐）
        if (s.hasCaption) {
          Text('字幕')
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('#9E000000')
            .borderRadius(RADIUS_XS)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .position({ left: 6, bottom: 6 })
        }
        // 多选指示
        if (this.selectMode) {
          Text(this.isSelected(s.id) ? '✓' : '○')
            .fontSize(14)
            .fontColor(Color.White)
            .width(24)
            .height(24)
            .textAlign(TextAlign.Center)
            .backgroundColor(this.isSelected(s.id) ? this.theme.brandColor : '#8C000000')
            .borderRadius(RADIUS_CARD)
            .position({ left: 6, top: 6 })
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
    .gesture(
      // 长按卡片：进入多选并选中这一张（搜索结果里同样可用）
      LongPressGesture({ repeat: false, duration: 400 })
        .onAction(() => {
          if (!this.selectMode) {
            this.selectMode = true
          }
          if (!this.isSelected(s.id)) {
            this.toggleSelect(s.id)
          }
        })
    )
    }
  }

  /* ---------------- 批量面板 ---------------- */

  /** 顶栏任务按钮的角标：队列里还有任务（含刚结束未清理的）就显示 */
  private taskBadgeCount(): number {
    const stamp: number = this.batchVersion
    const list: BatchJob[] = BatchQueue.instance.list()
    if (list.length === 0) {
      return 0
    }
    return list.length
  }

  private panelTitle(): string {
    if (this.panel === 'tag') {
      return '批量加标签'
    }
    if (this.panel === 'performer') {
      return '批量加演员'
    }
    if (this.panel === 'studio') {
      return '批量设工作室'
    }
    if (this.panel === 'group') {
      return '批量加集合'
    }
    if (this.panel === 'merge') {
      return L10n.translate('合并到')
    }
    return ''
  }

  private closePanel(): void {
    this.panel = ''
    this.optItems = []
    this.optPicked = []
    this.optQuery = ''
  }

  /** 打开面板并加载候选 */
  private async openPanel(kind: string): Promise<void> {
    this.panel = kind
    this.optQuery = ''
    this.optPicked = []
    this.optItems = []
    if (kind === 'merge') {
      // 合并候选 = 已选的短片
      for (let i = 0; i < this.scenes.length; i++) {
        const sc = this.scenes[i]
        if (this.isSelected(sc.id)) {
          this.optItems.push(new BatchOption(sc.id, sc.title.length > 0 ? sc.title : sc.id))
        }
      }
      return
    }
    this.optLoading = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      if (kind === 'tag' || kind === 'performer' || kind === 'studio') {
        // 面板只需要 id + name：走 PickCache 精简候选，命中缓存不发请求
        const opts: PickItem[] = await loadOptions(api, kind)
        for (let i = 0; i < opts.length; i++) {
          this.optItems.push(new BatchOption(opts[i].id, opts[i].name))
        }
      } else if (kind === 'group') {
        // 集合没有精简缓存（PickCache 只覆盖 tag / performer / studio），保持直连
        const raw = await api.findGroups(1, 300, 'name', 'ASC')
        for (let i = 0; i < raw.length; i++) {
          const d = raw[i]
          this.optItems.push(new BatchOption(d.id === undefined ? '' : d.id,
            d.name === undefined ? '' : d.name))
        }
      }
    } catch (e) {
      this.toast = '加载候选失败：' + (e as Error).message
    }
    this.optLoading = false
  }

  private toggleOpt(id: string): void {
    if (this.panel === 'merge' || this.panel === 'studio') {
      // 单选
      this.optPicked = [id]
      return
    }
    const out: string[] = []
    let had: boolean = false
    for (let i = 0; i < this.optPicked.length; i++) {
      if (this.optPicked[i] === id) {
        had = true
      } else {
        out.push(this.optPicked[i])
      }
    }
    if (!had) {
      out.push(id)
    }
    this.optPicked = out
  }

  private isOptPicked(id: string): boolean {
    for (let i = 0; i < this.optPicked.length; i++) {
      if (this.optPicked[i] === id) {
        return true
      }
    }
    return false
  }

  private filteredOpts(): BatchOption[] {
    const q: string = this.optQuery.trim().toLowerCase()
    if (q.length === 0) {
      return this.optItems
    }
    const out: BatchOption[] = []
    for (let i = 0; i < this.optItems.length; i++) {
      if (this.optItems[i].name.toLowerCase().indexOf(q) >= 0) {
        out.push(this.optItems[i])
      }
    }
    return out
  }

  /** 执行批量写入（走后台队列） */
  private async applyBatch(): Promise<void> {
    if (this.optPicked.length === 0 || this.selected.length === 0) {
      return
    }
    const ids: string[] = this.selected.slice()
    const picked: string[] = this.optPicked.slice()
    const kind: string = this.panel
    const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)

    if (kind === 'merge') {
      // 合并后谁当主文件：优先「已经刮削过」的那条（有标题/封面/演员/标签）
      let dest: string = picked[0]
      let bestScore: number = this.scrapedScoreOf(dest)
      for (let i = 0; i < ids.length; i++) {
        const sc: number = this.scrapedScoreOf(ids[i])
        if (sc > bestScore) {
          bestScore = sc
          dest = ids[i]
        }
      }
      const rest: string[] = []
      for (let i = 0; i < ids.length; i++) {
        if (ids[i] !== dest) {
          rest.push(ids[i])
        }
      }
      BatchQueue.instance.start('合并 ' + rest.length.toString() + ' 条', rest,
        async (id: string): Promise<boolean> => {
          return await api.mergeScenes([id], dest, true, true, '')
        })
      this.toast = '已提交合并任务：' + rest.length.toString() + ' 条' +
        (dest !== picked[0] ? '（主文件已改为刮削过的那条）' : '')
    } else if (kind === 'tag') {
      // 已经有这些标签的直接跳过
      const todo: string[] = []
      for (let i = 0; i < ids.length; i++) {
        if (!this.hasAllTags(ids[i], picked)) {
          todo.push(ids[i])
        }
      }
      const skipped: number = ids.length - todo.length
      if (todo.length > 0) {
        BatchQueue.instance.start('批量加标签', todo, async (id: string): Promise<boolean> => {
          const next: string[] = this.tagIdsOf(id).slice()
          for (let i = 0; i < picked.length; i++) {
            if (next.indexOf(picked[i]) < 0) {
              next.push(picked[i])
            }
          }
          return await api.setSceneTags(id, next)
        })
      }
      this.toast = this.batchToast('加标签', todo.length, skipped)
    } else if (kind === 'performer') {
      const todo: string[] = []
      for (let i = 0; i < ids.length; i++) {
        if (!this.hasAllPerformers(ids[i], picked)) {
          todo.push(ids[i])
        }
      }
      const skipped: number = ids.length - todo.length
      if (todo.length > 0) {
        BatchQueue.instance.start('批量加演员', todo, async (id: string): Promise<boolean> => {
          const next: string[] = this.performerIdsOf(id).slice()
          for (let i = 0; i < picked.length; i++) {
            if (next.indexOf(picked[i]) < 0) {
              next.push(picked[i])
            }
          }
          return await api.setScenePerformers(id, next)
        })
      }
      this.toast = this.batchToast('加演员', todo.length, skipped)
    } else if (kind === 'studio') {
      const studio: string = picked[0]
      const todo: string[] = []
      for (let i = 0; i < ids.length; i++) {
        if (this.studioIdOf(ids[i]) !== studio) {
          todo.push(ids[i])
        }
      }
      const skipped: number = ids.length - todo.length
      if (todo.length > 0) {
        BatchQueue.instance.start('批量设工作室', todo, async (id: string): Promise<boolean> => {
          return await api.setSceneStudio(id, studio)
        })
      }
      this.toast = this.batchToast('设工作室', todo.length, skipped)
    } else if (kind === 'group') {
      // 先取各短片已有集合，已在其中的跳过
      let rows: SceneGroupRow[] = []
      try {
        rows = await api.sceneGroupIds(ids)
      } catch (e) {
        this.toast = '读取集合失败：' + (e as Error).message
        return
      }
      const map: Map<string, string[]> = new Map<string, string[]>()
      for (let i = 0; i < rows.length; i++) {
        map.set(rows[i].sceneId, rows[i].groupIds)
      }
      const todo: string[] = []
      for (let i = 0; i < ids.length; i++) {
        const cur: string[] = map.get(ids[i]) === undefined ? [] : (map.get(ids[i]) as string[])
        let all: boolean = true
        for (let k = 0; k < picked.length; k++) {
          if (cur.indexOf(picked[k]) < 0) {
            all = false
          }
        }
        if (!all) {
          todo.push(ids[i])
        }
      }
      const skipped: number = ids.length - todo.length
      if (todo.length > 0) {
        BatchQueue.instance.start('批量加集合', todo, async (id: string): Promise<boolean> => {
          const base: string[] = map.get(id) === undefined ? [] : (map.get(id) as string[])
          const next: string[] = base.slice()
          for (let i = 0; i < picked.length; i++) {
            if (next.indexOf(picked[i]) < 0) {
              next.push(picked[i])
            }
          }
          return await api.setSceneGroups(id, next)
        })
      }
      this.toast = this.batchToast('加集合', todo.length, skipped)
    }

    this.closePanel()
    this.selectMode = false
    this.selected = []
  }

  private batchToast(action: string, todo: number, skipped: number): string {
    if (todo === 0) {
      return '所选条目都已' + action + '，无需处理'
    }
    const base: string = '已提交后台任务：' + action + ' ' + todo.toString() + ' 条'
    return skipped > 0 ? (base + '（跳过 ' + skipped.toString() + ' 条重复）') : base
  }

  private hasAllTags(sceneId: string, tagIds: string[]): boolean {
    const cur: string[] = this.tagIdsOf(sceneId)
    for (let i = 0; i < tagIds.length; i++) {
      if (cur.indexOf(tagIds[i]) < 0) {
        return false
      }
    }
    return true
  }

  private hasAllPerformers(sceneId: string, performerIds: string[]): boolean {
    const cur: string[] = this.performerIdsOf(sceneId)
    for (let i = 0; i < performerIds.length; i++) {
      if (cur.indexOf(performerIds[i]) < 0) {
        return false
      }
    }
    return true
  }

  private studioIdOf(sceneId: string): string {
    for (let i = 0; i < this.scenes.length; i++) {
      if (this.scenes[i].id === sceneId) {
        return this.scenes[i].studioId
      }
    }
    return ''
  }

  /** 刮削完整度打分：合并时用来决定让哪条当主文件 */
  private scrapedScoreOf(sceneId: string): number {
    for (let i = 0; i < this.scenes.length; i++) {
      const s: Scene = this.scenes[i]
      if (s.id !== sceneId) {
        continue
      }
      let n: number = 0
      if (s.title.length > 0) {
        n = n + 5
      }
      if (s.poster.length > 0) {
        n = n + 4
      }
      if (s.details.length > 0) {
        n = n + 2
      }
      if (s.date.length > 0) {
        n = n + 1
      }
      if (s.studioId.length > 0) {
        n = n + 3
      }
      n = n + Math.min(s.performerRefs.length, 5)
      n = n + Math.min(s.tagIds.length, 5)
      if (s.rating100 > 0) {
        n = n + 2
      }
      return n
    }
    return 0
  }

  private tagIdsOf(sceneId: string): string[] {
    for (let i = 0; i < this.scenes.length; i++) {
      if (this.scenes[i].id === sceneId) {
        return this.scenes[i].tagIds
      }
    }
    return []
  }

  private performerIdsOf(sceneId: string): string[] {
    for (let i = 0; i < this.scenes.length; i++) {
      const sc = this.scenes[i]
      if (sc.id === sceneId) {
        const out: string[] = []
        for (let k = 0; k < sc.performerRefs.length; k++) {
          out.push(sc.performerRefs[k].id)
        }
        return out
      }
    }
    return []
  }

  /* ---------------- 多选 ---------------- */


  /** 全选当前已加载的短片 */
  private selectAll(): void {
    const all: string[] = []
    for (let i = 0; i < this.scenes.length; i++) {
      all.push(this.scenes[i].id)
    }
    this.selected = all
  }


  private toggleSelect(id: string): void {
    const out: string[] = []
    let found: boolean = false
    for (let i = 0; i < this.selected.length; i++) {
      if (this.selected[i] === id) {
        found = true
      } else {
        out.push(this.selected[i])
      }
    }
    if (!found) {
      out.push(id)
    }
    this.selected = out
    // 与跨平台版一致：取消到空自动退出多选
    if (out.length === 0) {
      this.selectMode = false
    }
  }

  private isSelected(id: string): boolean {
    for (let i = 0; i < this.selected.length; i++) {
      if (this.selected[i] === id) {
        return true
      }
    }
    return false
  }

  /** 选中条目里是否还有未收藏的（收藏 = 带 FAVORITE 标签，与 SJP 一致） */
  private allSelectedFav(): boolean {
    if (this.selected.length === 0) {
      return false
    }
    for (let i = 0; i < this.scenes.length; i++) {
      const sc = this.scenes[i]
      if (this.isSelected(sc.id) && !this.isFavScene(sc)) {
        return false
      }
    }
    return true
  }

  /** 这条是否已收藏（带收藏标签） */
  private isFavScene(sc: Scene): boolean {
    if (this.favTagId.length === 0) {
      return false
    }
    return sc.tagIds.indexOf(this.favTagId) >= 0
  }

  /** 收藏按钮文案：全部已收藏时显示「已收藏」，否则「收藏」 */
  private favBtnLabel(): string {
    return this.allSelectedFav() ? '已收藏' : '收藏'
  }

  /** 一键切换：全已收藏 → 取消收藏；否则全部收藏 */
  private batchToggleFav(): void {
    this.batchSetFav(!this.allSelectedFav())
  }

  /** 批量收藏 / 取消收藏：加 / 删 FAVORITE 标签 */
  private async batchSetFav(target: boolean): Promise<void> {
    if (this.busy || this.selected.length === 0) {
      return
    }
    this.busy = true
    const ids: string[] = this.selected.slice()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      if (this.favTagId.length === 0) {
        this.favTagId = await api.favoriteTagId()
      }
      const ok: boolean = await api.setScenesFavorite(ids, target)
      const created: boolean = ok && target && api.favoriteTagWasCreated()
      if (ok && created) {
        // 首次收藏刚自动建了标签：同步 id，卡片上的星标才会立刻亮
        this.favTagId = await api.favoriteTagId()
      }
      if (ok) {
        // 收藏变化要让收藏页的 sceneVersion 失配，下次进入 / 返回时刷新
        bumpScenes()
      }
      this.toast = ok
        ? ('已' + (target ? '收藏 ' : '取消收藏 ') + ids.length.toString() + ' 条' +
          (created ? '（已自动创建 FAVORITE 标签）' : ''))
        : '操作失败：服务端没有返回结果'
    } catch (e) {
      this.toast = '操作失败：' + (e as Error).message
    }
    this.busy = false
    this.selectMode = false
    this.selected = []
    // bumpScenes() 已让本页 sceneVersion 失配并触发一次静默刷新，这里不再 reload（避免重复拉两次）
  }

  /** 批量评分：organized 传 null = 不改，避免把整理状态覆盖成 false */
  private async applyBatchRating(rating100: number): Promise<void> {
    if (rating100 < 0 || this.selected.length === 0 || this.busy) {
      return
    }
    const ids: string[] = this.selected.slice()
    this.busy = true
    let done: boolean = false
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      done = await api.bulkUpdateScenes(ids, null, rating100)
      this.toast = done
        ? ('已设置评分：' + ids.length.toString() + ' 条')
        : '操作失败：服务端没有返回结果'
    } catch (e) {
      this.toast = '设置评分失败：' + (e as Error).message
    }
    this.busy = false
    this.editMode = ''
    if (done) {
      bumpScenes()
      this.selectMode = false
      this.selected = []
    }
  }

  /** 批量整理状态：rating100 传 -1 = 不改评分 */
  private async applyBatchOrganized(organized: number): Promise<void> {
    if (organized < 0 || this.selected.length === 0 || this.busy) {
      return
    }
    const ids: string[] = this.selected.slice()
    const target: boolean = organized === 1
    this.busy = true
    let done: boolean = false
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      done = await api.bulkUpdateScenes(ids, target, -1)
      this.toast = done
        ? ((target ? '已标记整理：' : '已取消整理：') + ids.length.toString() + ' 条')
        : '操作失败：服务端没有返回结果'
    } catch (e) {
      this.toast = '修改整理状态失败：' + (e as Error).message
    }
    this.busy = false
    this.editMode = ''
    if (done) {
      bumpScenes()
      this.selectMode = false
      this.selected = []
    }
  }

  private openDeleteConfirm(): void {
    this.deleteFiles = false
    this.typedConfirm = ''
    this.deleteError = ''
    this.deleteOpen = true
  }

  private closeDeleteConfirm(): void {
    this.deleteOpen = false
    this.deleteFiles = false
    this.typedConfirm = ''
    this.deleteError = ''
  }

  private canDelete(): boolean {
    if (!this.deleteFiles) {
      return true
    }
    return this.typedConfirm.trim() === '删除文件'
  }

  /** 批量删除：delete_file 由「同时删除磁盘文件」开关决定，默认不动文件 */
  private async doDeleteSelected(): Promise<void> {
    if (this.selected.length === 0 || this.busy || !this.canDelete()) {
      return
    }
    const ids: string[] = this.selected.slice()
    const withFile: boolean = this.deleteFiles
    this.busy = true
    let done: boolean = false
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      done = await api.destroyScenes(ids, withFile)
      this.toast = done
        ? ('已删除 ' + ids.length.toString() + ' 条' + (withFile ? '（含磁盘文件）' : '（文件保留）'))
        : '操作失败：服务端没有返回结果'
    } catch (e) {
      this.deleteError = '删除失败：' + (e as Error).message
      this.toast = this.deleteError
    }
    this.busy = false
    if (done) {
      this.closeDeleteConfirm()
      this.selectMode = false
      this.selected = []
      bumpScenes()
    }
  }

  /** 导出所选短片（与四个列表页同一套 exportObjects + 文件保存流程） */
  private async exportSelected(): Promise<void> {
    if (this.selected.length === 0 || this.busy) {
      return
    }
    const ids: string[] = this.selected.slice()
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const result: string = await api.exportObjects(['SCENE'], ids, true)
      if (result.length === 0) {
        throw new Error('服务端没有返回导出文件')
      }
      const url: string = Exporter.resolveUrl(AppSettings.instance.baseUrl, result)
      const ctx = getContext(this) as common.UIAbilityContext
      const saved: ExportSaveResult = await Exporter.downloadAndSave(ctx, url,
        'stashsift-scenes-' + Date.now().toString() + '.zip')
      this.toast = saved.ok ? ('已保存到：' + saved.path) : ('保存失败：' + saved.message)
    } catch (e) {
      this.toast = '导出失败：' + (e as Error).message
    }
    this.busy = false
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      Column() {
        GlassNavBar({
          title: L10n.translate('短片'),
          subtitle: '共 ' + this.scenes.length + ' 部',
          theme: this.theme,
          style: GlassStyle.REGULAR,
          showSearch: true,
          taskCount: this.taskBadgeCount(),
          onTaskTap: () => {
            router.pushUrl({ url: 'pages/StashTasksPage' })
          },
          searchActive: this.searchMode,
          onSearchTap: () => {
            // 一下展开、再一下收起；收起时只有关键词真的变了才重拉
            this.searchMode = !this.searchMode
            if (!this.searchMode) {
              const hadKeyword: boolean = this.keyword.trim().length > 0
              this.keyword = ''
              if (hadKeyword) {
                this.reload()
              }
            }
          }
        })

        // 后台静默刷新：有旧数据时只在导航栏下方显示一条细进度条，不整页 Loading
        RefreshBar({ visible: this.refreshing, color: this.theme.brandColor })

        if (this.errorText.length > 0 && this.scenes.length > 0) {
          Text(this.errorText)
            .fontSize(11)
            .fontColor('#FFE84026')
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: 2, bottom: 2 })
        }

        // 工具行：排序字段 + 切换顺序 + 筛选 + 多选
        if (this.searchMode) {
          Row() {
            SymbolGlyph($r('sys.symbol.magnifyingglass'))
              .fontSize(15)
              .fontColor([this.theme.textSecondary])
              .margin({ right: 6 })
            TextInput({ text: this.keyword, placeholder: '搜索标题 / 演员 / 标签 / 工作室' })
              .fontSize(14)
              .fontColor(this.theme.textPrimary)
              .placeholderColor(this.theme.textSecondary)
              .layoutWeight(1)
              .backgroundColor(Color.Transparent)
              .padding(0)
              .onChange((v: string) => {
                this.keyword = v
              })
              .onSubmit(() => {
                this.reload()
              })
            if (this.keyword.length > 0) {
              Pressable({
                onTap: () => {
                  this.keyword = ''
                  this.reload()
                },
                haptic: true
              }) {
                SymbolGlyph($r('sys.symbol.xmark'))
                  .fontSize(14)
                  .fontColor([this.theme.textSecondary])
                  .margin({ left: 6 })
              }
            }
          }
          .width('100%')
          .height(40)
          .padding({ left: GAP_M, right: GAP_M, top: 8, bottom: 8 })
          .backgroundColor(this.theme.cardBg)
          .borderRadius(RADIUS_CHIP)
          .border({ width: 1, color: this.theme.cardBorder })
          .margin({ top: 8, bottom: 6 })
        } else {
          Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
            // 按钮一：排序字段（点击弹菜单）
            Pressable({ haptic: true }) {
              Row() {
                Text(L10n.translate(this.sorts[this.sortIndex].label))
                  .fontSize(12)
                  .fontColor(this.theme.textPrimary)
                SymbolGlyph($r('sys.symbol.chevron_down'))
                  .fontSize(10)
                  .fontColor([this.theme.textSecondary])
              }
              .flexShrink(0)
              .margin({ right: 6 })
              .padding({ left: GAP_M, right: GAP_S, top: 7, bottom: 7 })
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
              .bindMenu(this.sortMenu())
            }

            // 按钮二：切换顺序（↓ 降序 / ↑ 升序）
            Pressable({
              onTap: () => {
                this.sortDir = this.sortDir === 'DESC' ? 'ASC' : 'DESC'
                this.reload()
              },
              haptic: true
            }) {
              Row() {
                Text(this.sortDir === 'DESC' ? L10n.translate('↓ 降序') : L10n.translate('↑ 升序'))
                  .fontSize(12)
                  .fontColor(this.theme.brandColor)
              }
              .flexShrink(0)
              .margin({ right: 6 })
              .padding({ left: GAP_M, right: GAP_M, top: 7, bottom: 7 })
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
            }

            // 按钮三：筛选
            Pressable({
              onTap: () => {
                router.pushUrl({ url: 'pages/SceneFilterPage' })
              },
              haptic: true
            }) {
              Text(SceneFilterState.instance.isEmpty()
                ? '筛选'
                : ('筛选 · ' + SceneFilterState.instance.activeCount().toString()))
                .fontSize(12)
                .fontColor(SceneFilterState.instance.isEmpty() ? this.theme.textSecondary : Color.White)
                .backgroundColor(SceneFilterState.instance.isEmpty()
                  ? this.theme.chipBg : this.theme.brandColor)
                .borderRadius(RADIUS_CHIP)
                .padding({ left: GAP_M, right: GAP_M, top: 7, bottom: 7 })
                .margin({ right: 6 })
            }

            // 按钮四：多选
            Pressable({
              onTap: () => {
                this.selectMode = !this.selectMode
                this.selected = []
              },
              haptic: true
            }) {
              Text(this.selectMode ? ('已选 ' + this.selected.length.toString()) : '多选')
                .fontSize(12)
                .fontColor(this.selectMode ? Color.White : this.theme.textSecondary)
                .backgroundColor(this.selectMode ? this.theme.brandColor : this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .padding({ left: GAP_M, right: GAP_M, top: 7, bottom: 7 })
            }
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE })
          .margin({ top: 8, bottom: 6 })
        }

        // 待整理条件（从资料库卡片进入）：筛选页不展示它，这里给一个清除入口
        if (this.healthKey.length > 0) {
          Row() {
            Row() {
              Text('待整理 · ' + this.healthLabel() +
                (this.totalCount >= 0 ? (' · 共 ' + this.totalCount.toString() + ' 条') : ''))
                .fontSize(12)
                .fontColor(this.theme.brandColor)
                .maxLines(1)
                .layoutWeight(1)
              Text('清除')
                .fontSize(12)
                .fontColor(this.theme.textSecondary)
                .margin({ left: GAP_S })
            }
            .layoutWeight(1)
            .padding({ left: GAP_M, right: GAP_M, top: 7, bottom: 7 })
            .backgroundColor(this.theme.chipBg)
            .borderRadius(RADIUS_CHIP)
            .onClick(() => {
              tapFeedback()
              this.healthKey = ''
              this.totalCount = -1
              this.reload()
            })
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE })
          .margin({ bottom: 6 })
        }

        // 网格（Refresh 的直接子节点必须是可滚动组件，所以只包 Grid，不包空态）
        if (!this.loading && this.scenes.length === 0) {
          Column() {
            Text(this.errorText.length > 0 ? this.errorText : L10n.translate('没有短片'))
              .fontSize(14)
              .fontColor(this.errorText.length > 0 ? '#FFE84026' : this.theme.textSecondary)
            Button(L10n.translate('重试'))
              .height(34)
              .fontSize(14)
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
          Refresh({ refreshing: $$this.pullRefreshing, promptText: '下拉刷新列表' }) {
          Grid(this.scroller) {
            ForEach(this.scenes, (s: Scene) => {
              GridItem() {
                this.sceneCard(s)
              }
            }, (s: Scene) => s.id)

            if (this.loading) {
              GridItem() {
                Row() {
                  LoadingProgress().width(22).height(22)
                  Text('加载中…')
                    .fontSize(12)
                    .fontColor(this.theme.textSecondary)
                    .margin({ left: 6 })
                }
                .justifyContent(FlexAlign.Center)
                .width('100%')
                .height(44)
              }
              .columnStart(0)
              .columnEnd(1)
            }
          }
          .onScrollStop(() => {
            ScrollMemory.save('sceneList', this.scroller.currentOffset().yOffset)
          })
          .columnsTemplate(columnsTemplate(layoutFor(this.winW).columns))
          .columnsGap(layoutFor(this.winW).gap)
          .rowsGap(layoutFor(this.winW).gap + 2)
          .width('100%')
          .height('100%')
          .padding({
            left: layoutFor(this.winW).pagePadding,
            right: layoutFor(this.winW).pagePadding,
            top: 6,
            bottom: this.selectMode ? 8 : 96
          })
          .onReachEnd(() => {
            this.load()
          })
          }
          .layoutWeight(1)
          .width('100%')
          .onRefreshing(() => {
            this.pullRefresh()
          })
        }

        if (this.toast.length > 0) {
          Text(this.toast)
            .fontSize(12)
            .fontColor('#FF64BB5C')
            .width('100%')
            .textAlign(TextAlign.Center)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .padding({ top: 4, bottom: 4 })
        }

        // 批量操作栏（多动作，横向可滚动）
        if (this.selectMode) {
          Row() {
            Column() {
              Scroll() {
                Row() {
                  this.batchBtn(L10n.translate('全选'), () => {
                    this.selectAll()
                  })
                  this.batchBtn(L10n.translate('取消选择'), () => {
                    this.selected = []
                    this.selectMode = false
                  })
                  this.batchBtn(this.favBtnLabel(), () => {
                    this.batchToggleFav()
                  })
                  this.batchBtn('评分', () => {
                    this.editMode = 'rate'
                  })
                  this.batchBtn('整理', () => {
                    this.editMode = 'organize'
                  })
                  this.batchBtn('标签', () => {
                    this.openPanel('tag')
                  })
                  this.batchBtn('演员', () => {
                    this.openPanel('performer')
                  })
                  this.batchBtn('工作室', () => {
                    this.openPanel('studio')
                  })
                  this.batchBtn('集合', () => {
                    this.openPanel('group')
                  })
                  this.batchBtn('合并', () => {
                    this.openPanel('merge')
                  })
                  this.batchBtn('导出', () => {
                    this.exportSelected()
                  })
                  this.batchBtnDanger('删除', () => {
                    this.openDeleteConfirm()
                  })
                }
                .height(44)
                .alignItems(VerticalAlign.Center)
                .padding({ left: 8, right: 8 })
              }
              .height(44)
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .width('100%')
            }
            .layoutWeight(1)
            .height(44)
            .backgroundColor(this.theme.cardBg)
            .backgroundEffect({ radius: 30, saturation: 1.35 })
            .borderRadius(22)
            .border({ width: 1, color: this.theme.cardBorder })
            .shadow({ radius: 24, color: this.theme.cardShadow })
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE })
          .margin({ bottom: DOCK_H + DOCK_MARGIN })
        }
      }
      .width('100%')
      .height('100%')

      // 悬浮胶囊底栏：始终显示，批量操作栏浮在它上面
      GlassDock({ current: 1, isRoot: false, theme: this.theme })
      if (this.panel.length > 0) {
        this.panelSheet()
      }

      // 批量评分 / 整理状态：复用批量编辑面板（收藏项关掉，短片批量收藏走顶部的收藏按钮）
      if (this.editMode.length > 0) {
        Column() {
          BatchEditSheet({
            count: this.selected.length,
            theme: this.theme,
            busy: this.busy,
            allowFavorite: false,
            allowRating: this.editMode === 'rate',
            allowOrganized: this.editMode === 'organize',
            onClose: () => {
              this.editMode = ''
            },
            onApply: (favorite: number, rating100: number) => {
              this.applyBatchRating(rating100)
            },
            onApplyOrganized: (organized: number) => {
              this.applyBatchOrganized(organized)
            }
          })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .backgroundColor('#66000000')
        .onClick(() => {
        })
      }

      // 批量删除确认：默认只删库内记录，勾选删文件后必须手输确认
      if (this.deleteOpen) {
        Column() {
          Column() {
            Text('删除所选短片')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.textPrimary)
              .width('100%')

            Text('将删除 ' + this.selected.length.toString() + ' 条短片记录')
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
              .width('100%')
              .margin({ top: GAP_S })

            Row() {
              Column() {
                Text('同时删除磁盘文件').fontSize(13).fontColor(this.theme.textPrimary)
                Text('默认只删库内记录，文件留在磁盘上')
                  .fontSize(10)
                  .fontColor(this.theme.textSecondary)
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.deleteFiles })
                .selectedColor(HMS_ERROR)
                .onChange((on: boolean) => {
                  this.deleteFiles = on
                  this.typedConfirm = ''
                  this.deleteError = ''
                })
            }
            .width('100%')
            .margin({ top: GAP_M })

            if (this.deleteFiles) {
              Text('文件将被永久删除，无法恢复。请输入「删除文件」确认：')
                .fontSize(11)
                .fontColor(HMS_ERROR)
                .width('100%')
                .margin({ top: GAP_S })

              TextInput({ text: this.typedConfirm, placeholder: '删除文件' })
                .fontSize(14)
                .height(40)
                .width('100%')
                .backgroundColor(this.theme.chipBg)
                .fontColor(this.theme.textPrimary)
                .placeholderColor(this.theme.textSecondary)
                .borderRadius(RADIUS_CHIP)
                .padding({ left: 10, right: 10 })
                .margin({ top: GAP_S })
                .onChange((v: string) => {
                  this.typedConfirm = v
                })
            }

            if (this.deleteError.length > 0) {
              Text(this.deleteError)
                .fontSize(11)
                .fontColor(HMS_ERROR)
                .width('100%')
                .margin({ top: GAP_S })
            }

            Row() {
              Button('取消')
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .backgroundColor(this.theme.chipBg)
                .fontColor(this.theme.textPrimary)
                .borderRadius(RADIUS_CHIP)
                .enabled(!this.busy)
                .onClick(() => {
                  tapFeedback()
                  this.closeDeleteConfirm()
                })
              Blank().width(GAP_S)
              Button(this.deleteFiles ? '删除（含文件）' : '删除')
                .layoutWeight(1)
                .height(40)
                .fontSize(14)
                .backgroundColor(HMS_ERROR)
                .fontColor(Color.White)
                .borderRadius(RADIUS_CHIP)
                .enabled(!this.busy && this.canDelete())
                .opacity(this.canDelete() ? 1 : 0.4)
                .onClick(() => {
                  if (this.canDelete() && !this.busy) {
                    this.doDeleteSelected()
                  }
                })
            }
            .width('100%')
            .margin({ top: GAP_M })
          }
          .width('86%')
          .padding(20)
          .backgroundColor(this.theme.surfaceBg)
          .borderRadius(RADIUS_CARD)
          .border({ width: 1, color: this.theme.cardBorder })
          .shadow({ radius: 30, color: this.theme.cardShadow })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#66000000')
        .onClick(() => {
        })
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 160,
      colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  @Builder
  batchBtn(label: string, onTap: () => void) {
    Pressable({ onTap: onTap, haptic: true }) {
      Text(label)
        .fontSize(11)
        .fontColor(this.theme.textPrimary)
        .backgroundColor(this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .margin({ right: 6 })
        .height(28)
        .textAlign(TextAlign.Center)
    }
  }
  /** 破坏性动作（删除）用红色文字区分 */
  @Builder
  batchBtnDanger(label: string, onTap: () => void) {
    Pressable({ onTap: onTap, haptic: true }) {
      Text(label)
        .fontSize(11)
        .fontColor(HMS_ERROR)
        .backgroundColor(this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .margin({ right: 6 })
        .height(28)
        .textAlign(TextAlign.Center)
    }
  }

  @Builder
  panelSheet() {
    Column() {
      // 标题栏
      Row() {
        Text(this.panelTitle())
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
        Blank()
        Pressable({
          onTap: () => {
            this.closePanel()
          },
          haptic: true
        }) {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(18)
            .fontColor([this.theme.textPrimary])
            .padding(6)
        }
      }
      .width('100%')
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 14, bottom: 8 })

      // 搜索
      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(14)
          .fontColor([this.theme.textSecondary])
          .margin({ right: 6 })
        TextInput({ text: this.optQuery, placeholder: '搜索' })
          .layoutWeight(1)
          .fontSize(13)
          .height(30)
          .backgroundColor(Color.Transparent)
          .placeholderColor(this.theme.textSecondary)
          .fontColor(this.theme.textPrimary)
          .onChange((v: string) => {
            this.optQuery = v
          })
      }
      .width('100%')
      .height(38)
      .padding({ left: GAP_M, right: GAP_M })
      .backgroundColor(this.theme.chipBg)
      .borderRadius(RADIUS_CHIP)
      .margin({ left: PAD_PAGE, right: PAD_PAGE, bottom: 8 })

      if (this.optLoading) {
        Row() {
          LoadingProgress().width(20).height(20)
          Text('加载中…').fontSize(12).fontColor(this.theme.textSecondary).margin({ left: 6 })
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 4 }) {
          ForEach(this.filteredOpts(), (o: BatchOption) => {
            ListItem() {
              Pressable({
                onTap: () => {
                  this.toggleOpt(o.id)
                }
              }) {
                Row() {
                  Text(o.name)
                    .fontSize(13)
                    .fontColor(this.theme.textPrimary)
                    .layoutWeight(1)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  SymbolGlyph(this.isOptPicked(o.id)
                    ? $r('sys.symbol.checkmark_circle_fill')
                    : $r('sys.symbol.circle'))
                    .fontSize(18)
                    .fontColor([this.isOptPicked(o.id) ? this.theme.brandColor : this.theme.textSecondary])
                }
                .width('100%')
                .padding({ left: GAP_M, right: GAP_M, top: 10, bottom: 10 })
              }
            }
          }, (o: BatchOption) => o.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE })
        .scrollBar(BarState.Off)
      }

      // 底部操作
      Row() {
        Text('已选 ' + this.optPicked.length.toString())
          .fontSize(12)
          .fontColor(this.theme.textSecondary)
          .layoutWeight(1)
        Button('取消')
          .height(34)
          .fontSize(13)
          .backgroundColor(this.theme.chipBg)
          .fontColor(this.theme.textPrimary)
          .borderRadius(RADIUS_CHIP)
          .onClick(() => {
            tapFeedback()
            this.closePanel()
          })
        Button(this.panel === 'merge' ? L10n.translate('合并') : L10n.translate('应用'))
          .height(34)
          .fontSize(13)
          .backgroundColor(this.theme.brandColor)
          .fontColor(Color.White)
          .borderRadius(RADIUS_CHIP)
          .margin({ left: 8 })
          .enabled(this.optPicked.length > 0)
          .onClick(() => {
            tapFeedback()
            this.applyBatch()
          })
      }
      .width('100%')
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 8, bottom: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.bd.mid)
    .onClick(() => {
    })
  }

}
