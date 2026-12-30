/**
 * StashSift — 工作室列表（ArkTS 原生）
 */
import { common } from '@kit.AbilityKit'
import { router, promptAction } from '@kit.ArkUI'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Studio, StudioDto } from '../models/Models'
import { GlassCard } from '../components/GlassCard'
import { ScrollMemory } from '../common/ScrollMemory'
import { ListCache } from '../common/ListCache'
import { RefreshBar } from '../components/RefreshBar'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassStyle, GlassTheme, GLASS_THEME_LIGHT, GlassBackdrop, currentGlassTheme, currentBackdrop, buildMaterial } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import { RADIUS_CARD, RADIUS_CHIP, PAD_PAGE, GAP_S } from '../common/Responsive'
import { SortBar } from '../components/SortBar'
import { SortOption, STUDIO_SORTS, buildSortMenu } from '../common/Sorts'
import { PickCache } from '../common/OptionCache'
import { Pressable } from '../components/Pressable'
import { BatchSelectBar, BatchAction } from '../components/BatchSelectBar'
import { BatchEditSheet } from '../components/BatchEditSheet'
import { Exporter, ExportSaveResult } from '../common/Exporter'

/** 层级树视图的一行：缩进深度 + 是否有子工作室 */
class StudioTreeNode {
  id: string
  name: string
  sceneCount: number
  favorite: boolean
  depth: number
  hasChildren: boolean

  constructor(id: string, name: string, sceneCount: number, favorite: boolean,
    depth: number, hasChildren: boolean) {
    this.id = id
    this.name = name
    this.sceneCount = sceneCount
    this.favorite = favorite
    this.depth = depth
    this.hasChildren = hasChildren
  }
}

@Entry
@Component
struct StudioListPage {
  @State items: Studio[] = []
  /** 下拉刷新中（Refresh 双向绑定） */
  @State pullRefreshing: boolean = false
  /** 后台静默刷新中（顶部细进度条） */
  @State refreshing: boolean = false
  @State loading: boolean = false
  @State hasMore: boolean = true
  private page: number = 1
  /** 统一的刷新入口：同一时刻只允许一个刷新在飞，避免并发重复请求 */
  private inflight: Promise<void> | null = null
  /** 在途期间又收到「排序 / 搜索变了，回第一页重拉」的请求 */
  private reloadQueued: boolean = false
  /** 在途期间又收到普通刷新请求（版本变化 / 下拉 / 重试） */
  private refreshQueued: boolean = false
  private scroller: Scroller = new Scroller()
  @State sortIndex: number = 0
  @State sortDir: string = ''
  @State searchMode: boolean = false
  @State keyword: string = ''
  @State showNew: boolean = false
  @State newName: string = ''
  @State busy: boolean = false
  /** 跳详情节流标记（防连点重复压栈） */
  private pushing: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State selectMode: boolean = false
  @State selected: string[] = []
  @State panel: string = ''
  @State bd: GlassBackdrop = currentBackdrop()
  /** 工作室层级树视图（与平铺列表互斥） */
  @State treeMode: boolean = false
  @State treeRows: StudioTreeNode[] = []
  @State treeLoading: boolean = false
  @State treeError: string = ''
  /** 已折叠的父工作室 id */
  @State collapsedIds: string[] = []
  @StorageProp('langVersion') langVersion: number = 0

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
    // 先把上一次成功拉到的数据灌进来秒开，再走统一刷新入口：
    // 新鲜就跳过网络，过期就后台静默刷新。
    this.hydrateFromCache()
    ScrollMemory.restore(this.scroller, 'studioList')
    this.refreshCurrent(false)
  }

  /** 用进程内缓存恢复列表与分页位置（缓存里没有就保持空，首屏再转圈） */
  private hydrateFromCache(): void {
    if (ListCache.studiosLoaded) {
      this.items = ListCache.studios.slice()
      if (this.items.length > 0) {
        this.page = Math.ceil(this.items.length / 60) + 1
        this.hasMore = this.items.length % 60 === 0
      }
    }
  }

  /** 当前排序 / 搜索签名：缓存新鲜度判断用 */
  private studiosSortKey(): string {
    const so: SortOption = STUDIO_SORTS[this.sortIndex]
    const dir: string = this.sortDir.length > 0 ? this.sortDir : so.dir
    return so.sort + ':' + dir + ':' + this.keyword.trim()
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
      ListCache.isFresh('studios', this.sceneVersion, this.studiosSortKey(), ListCache.TTL_MS)) {
      console.info('[StudioListPage] skip reason=fresh')
      return
    }
    this.refreshing = true
    try {
      await this.softRefresh()
    } finally {
      this.refreshing = false
    }
  }

  private async load(): Promise<void> {
    if (this.loading || this.refreshing || !this.hasMore) {
      return
    }
    this.loading = true
    const version: number = this.sceneVersion
    const sortKey: string = this.studiosSortKey()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const so: SortOption = STUDIO_SORTS[this.sortIndex]
      const dir: string = this.sortDir.length > 0 ? this.sortDir : so.dir
      const raw: StudioDto[] = await api.findStudiosLite(this.page, 60, so.sort, dir, this.keyword.trim())
      const list: Studio[] = Studio.listFromDto(raw)
      const merged: Studio[] = this.items.slice()
      for (let i = 0; i < list.length; i++) {
        merged.push(list[i])
      }
      this.items = merged
      this.hasMore = list.length === 60
      this.page = this.page + 1
      ListCache.putStudios(this.items, version, sortKey)
    } catch (e) {
      console.error('[StudioListPage] ' + (e as Error).message)
    }
    this.loading = false
    this.runQueuedRefresh()
  }

  /** 点卡片进详情：节流，避免连点把同一个详情页压两层 */
  private openDetail(id: string): void {
    if (this.pushing || id.length === 0) {
      return
    }
    this.pushing = true
    router.pushUrl({ url: 'pages/StudioDetailPage', params: { 'id': id } })
      .catch(() => {
        this.pushing = false
      })
    // 兜底解锁：正常返回时 onPageShow 也会解锁
    setTimeout(() => {
      this.pushing = false
    }, 800)
  }

  /** 排序 / 搜索 / 新建：回到第一页强制重拉；列表不清空，等新数据回来整体替换 */
  private reloadWithSort(): void {
    this.page = 1
    this.hasMore = true
    if (this.inflight !== null || this.loading) {
      this.reloadQueued = true
      return
    }
    this.refreshCurrent(true)
  }
  /** 新建工作室后从头刷新列表 */
  private async createStudio(): Promise<void> {
    const nm: string = this.newName.trim()
    if (nm.length === 0) {
      this.say('请输入工作室名称')
      return
    }
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const id: string = await api.createStudio(nm)
      if (id.length === 0) {
        this.say('新建失败')
      } else {
        this.say('已新建：' + nm)
        this.showNew = false
        this.newName = ''
        // 新建后清掉选择器缓存，编辑页的「父工作室」候选才看得到新项
        PickCache.studios = []
        if (this.treeMode) {
          // 树视图渲染的是 treeRows，必须重拉树；只刷新平铺 items 树不会更新
          this.loadTree()
        } else {
          this.reloadWithSort()
        }
      }
    } catch (e) {
      this.say('新建失败：' + (e as Error).message)
    }
    this.busy = false
  }

  private say(msg: string): void {
    try {
      promptAction.showToast({ message: msg, duration: 2000 })
    } catch (e) {
      console.error(msg)
    }
  }

  /* ---------------- 层级树视图 ---------------- */

  private toggleTreeMode(): void {
    this.treeMode = !this.treeMode
    if (this.treeMode) {
      this.exitSelect()
      this.showNew = false
      this.loadTree()
    } else {
      this.reloadWithSort()
    }
  }

  private toggleCollapse(id: string): void {
    const next: string[] = []
    let had: boolean = false
    for (let i = 0; i < this.collapsedIds.length; i++) {
      if (this.collapsedIds[i] === id) {
        had = true
      } else {
        next.push(this.collapsedIds[i])
      }
    }
    if (!had) {
      next.push(id)
    }
    this.collapsedIds = next
    this.rebuildTreeRowsFromCache()
  }

  /** 折叠状态变化时不必重新请求，用缓存的全量 DTO 重排 */
  private rebuildTreeRowsFromCache(): void {
    if (this.treeCache.length === 0) {
      this.loadTree()
      return
    }
    this.treeRows = this.buildTreeRows(this.treeCache)
  }

  private treeCache: StudioDto[] = []

  /** 树模式搜索：名称命中关键词的节点 + 其祖先链（父工作室保留，树才有上下文） */
  private filterTreeByKeyword(raw: StudioDto[]): StudioDto[] {
    const kw: string = this.keyword.trim().toLowerCase()
    if (kw.length === 0) {
      return raw
    }
    const byId: Map<string, StudioDto> = new Map<string, StudioDto>()
    for (let i = 0; i < raw.length; i++) {
      const d: StudioDto = raw[i]
      const id: string = d.id === undefined || d.id === null ? '' : d.id
      if (id.length > 0) {
        byId.set(id, d)
      }
    }
    const keep: Map<string, boolean> = new Map<string, boolean>()
    for (let i = 0; i < raw.length; i++) {
      const d: StudioDto = raw[i]
      const nm: string = d.name === undefined || d.name === null ? '' : d.name
      if (nm.toLowerCase().indexOf(kw) < 0) {
        continue
      }
      // 命中节点向上补祖先；keep 兼作环守卫
      let cur: StudioDto | undefined = d
      while (cur !== undefined) {
        const cid: string = cur.id === undefined || cur.id === null ? '' : cur.id
        if (cid.length === 0 || keep.has(cid)) {
          break
        }
        keep.set(cid, true)
        const p = cur.parent_studio
        const pid: string = p === undefined || p === null || p.id === undefined || p.id === null
          ? '' : p.id
        cur = pid.length > 0 ? byId.get(pid) : undefined
      }
    }
    const out: StudioDto[] = []
    for (let i = 0; i < raw.length; i++) {
      const d: StudioDto = raw[i]
      const id: string = d.id === undefined || d.id === null ? '' : d.id
      if (id.length > 0 && keep.has(id)) {
        out.push(d)
      }
    }
    return out
  }

  private buildTreeRows(rawIn: StudioDto[]): StudioTreeNode[] {
    // 树模式下的搜索：本地按关键词过滤（保留命中节点及其祖先链，维持层级上下文）
    const raw: StudioDto[] = this.filterTreeByKeyword(rawIn)
    const byParent: Map<string, StudioDto[]> = new Map<string, StudioDto[]>()
    const visited: Map<string, boolean> = new Map<string, boolean>()
    for (let i = 0; i < raw.length; i++) {
      const d: StudioDto = raw[i]
      const id: string = d.id === undefined || d.id === null ? '' : d.id
      if (id.length === 0) {
        continue
      }
      const p = d.parent_studio
      const pid: string = p === undefined || p === null || p.id === undefined || p.id === null
        ? '' : p.id
      const bucket: StudioDto[] | undefined = byParent.get(pid)
      if (bucket === undefined) {
        byParent.set(pid, [d])
      } else {
        bucket.push(d)
      }
    }
    const rows: StudioTreeNode[] = []
    this.walkTree(byParent, visited, '', 0, rows)
    // 父 id 指向已删除项或存在环时，把剩余节点补到顶层，避免丢数据
    for (let i = 0; i < raw.length; i++) {
      const d: StudioDto = raw[i]
      const id: string = d.id === undefined || d.id === null ? '' : d.id
      if (id.length === 0 || visited.has(id)) {
        continue
      }
      visited.set(id, true)
      const kids: StudioDto[] | undefined = byParent.get(id)
      const hasKids: boolean = kids !== undefined && kids.length > 0
      rows.push(new StudioTreeNode(id, d.name === undefined || d.name === null ? '' : d.name,
        d.scene_count === undefined || d.scene_count === null ? 0 : d.scene_count,
        d.favorite === true, 0, hasKids))
      if (hasKids) {
        if (!this.isCollapsed(id)) {
          this.walkTree(byParent, visited, id, 1, rows)
        } else {
          // 折叠隐藏的子树也要标 visited，否则会被当成孤儿补回顶层
          this.hideSubtree(byParent, visited, id)
        }
      }
    }
    return rows
  }

  /** 折叠时把整棵子树标记为「有意隐藏」（只标 visited，不产生行） */
  private hideSubtree(byParent: Map<string, StudioDto[]>, visited: Map<string, boolean>,
    parentId: string): void {
    const bucket: StudioDto[] | undefined = byParent.get(parentId)
    if (bucket === undefined) {
      return
    }
    for (let i = 0; i < bucket.length; i++) {
      const d: StudioDto = bucket[i]
      const id: string = d.id === undefined || d.id === null ? '' : d.id
      if (id.length === 0 || visited.has(id)) {
        continue
      }
      visited.set(id, true)
      this.hideSubtree(byParent, visited, id)
    }
  }

  /** 折叠判定：搜索态（keyword 非空）下视同全部展开，避免命中项被折叠祖先隐藏 */
  private isCollapsed(id: string): boolean {
    if (this.keyword.trim().length > 0) {
      return false
    }
    return this.collapsedIds.indexOf(id) >= 0
  }

  private walkTree(byParent: Map<string, StudioDto[]>, visited: Map<string, boolean>,
    parentId: string, depth: number, rows: StudioTreeNode[]): void {
    const bucket: StudioDto[] | undefined = byParent.get(parentId)
    if (bucket === undefined) {
      return
    }
    for (let i = 0; i < bucket.length; i++) {
      const d: StudioDto = bucket[i]
      const id: string = d.id === undefined || d.id === null ? '' : d.id
      if (id.length === 0 || visited.has(id)) {
        continue
      }
      visited.set(id, true)
      const kids: StudioDto[] | undefined = byParent.get(id)
      const hasKids: boolean = kids !== undefined && kids.length > 0
      rows.push(new StudioTreeNode(id, d.name === undefined || d.name === null ? '' : d.name,
        d.scene_count === undefined || d.scene_count === null ? 0 : d.scene_count,
        d.favorite === true, depth, hasKids))
      if (hasKids) {
        if (!this.isCollapsed(id)) {
          this.walkTree(byParent, visited, id, depth + 1, rows)
        } else {
          // 折叠隐藏的子树也要标 visited，否则会被孤儿兜底补回顶层
          this.hideSubtree(byParent, visited, id)
        }
      }
    }
  }

  private async loadTree(): Promise<void> {
    this.treeLoading = true
    this.treeError = ''
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const raw: StudioDto[] = await api.findStudiosTree()
      this.treeCache = raw
      this.treeRows = this.buildTreeRows(raw)
    } catch (e) {
      this.treeError = '加载层级树失败：' + (e as Error).message
    }
    this.treeLoading = false
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  /** 详情页改过名字 / 收藏 / 数量后回来要看到新值 */
  @StorageProp('sceneVersion') @Watch('onScenesChanged') sceneVersion: number = 0

  onScenesChanged(): void {
    // 详情页改名/收藏/写回后 bump 版本：静默替换已加载页，不清空，避免列表回顶
    if (this.treeMode) {
      this.loadTree()
    } else {
      this.refreshCurrent(false)
    }
  }

  /** 下拉刷新：强制重拉已加载的页（旧列表保留到数据回来） */
  private async pullRefresh(): Promise<void> {
    if (this.treeMode) {
      await this.loadTree()
    } else {
      await this.refreshCurrent(true)
    }
    this.pullRefreshing = false
  }

  /** 只重拉已加载的页并原地替换，保住滚动位置；返回是否成功 */
  private async softRefresh(): Promise<boolean> {
    if (this.loading) {
      return false
    }
    this.loading = true
    const version: number = this.sceneVersion
    const sortKey: string = this.studiosSortKey()
    let ok: boolean = false
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const so: SortOption = STUDIO_SORTS[this.sortIndex]
      const dir: string = this.sortDir.length > 0 ? this.sortDir : so.dir
      const pages: number = this.page > 1 ? this.page - 1 : 1
      const out: Studio[] = []
      let fetched: number = 1
      let full: boolean = true
      for (let p = 1; p <= pages; p++) {
        const raw: StudioDto[] = await api.findStudiosLite(p, 60, so.sort, dir, this.keyword.trim())
        const list: Studio[] = Studio.listFromDto(raw)
        for (let i = 0; i < list.length; i++) {
          out.push(list[i])
        }
        fetched = p
        full = list.length === 60
        if (!full) {
          break
        }
      }
      this.items = out
      this.hasMore = full
      this.page = fetched + 1
      ok = true
      ListCache.putStudios(this.items, version, sortKey)
    } catch (e) {
      console.error('[StudioListPage] softRefresh ' + (e as Error).message)
      this.say('刷新失败：' + (e as Error).message)
    }
    this.loading = false
    return ok
  }

  /** 系统深浅色变化时即时跟随 */
  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }
  /** 返回本页时刷新主题（设置页切换外观后立即生效） */
  onPageShow(): void {
    // 从详情页返回：解锁跳转节流
    this.pushing = false
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }
  private isSelected(id: string): boolean {
    return this.selected.includes(id)
  }

  private toggleSelect(id: string): void {
    const next: string[] = []
    let removed: boolean = false
    for (let i = 0; i < this.selected.length; i++) {
      if (this.selected[i] === id) {
        removed = true
      } else {
        next.push(this.selected[i])
      }
    }
    if (!removed) {
      next.push(id)
    }
    this.selected = next
  }

  private startSelect(id: string): void {
    if (id.length === 0) {
      return
    }
    this.selectMode = true
    if (!this.isSelected(id)) {
      this.toggleSelect(id)
    }
  }

  private exitSelect(): void {
    this.selectMode = false
    this.selected = []
    this.panel = ''
  }

  private batchActions(): BatchAction[] {
    const all: boolean = this.items.length > 0 && this.selected.length >= this.items.length
    return [
      new BatchAction('all', all ? '取消全选' : '全选', this.items.length > 0),
      new BatchAction('edit', '编辑', this.selected.length > 0),
      new BatchAction('export', '导出', this.selected.length > 0),
      new BatchAction('delete', '删除', this.selected.length > 0),
      new BatchAction('exit', '退出多选', true)
    ]
  }

  private onBatchAction(key: string): void {
    if (key === 'exit') {
      this.exitSelect()
    } else if (key === 'all') {
      const all: boolean = this.items.length > 0 && this.selected.length >= this.items.length
      if (all) {
        this.selected = []
      } else {
        const ids: string[] = []
        for (let i = 0; i < this.items.length; i++) {
          ids.push(this.items[i].id)
        }
        this.selected = ids
      }
    } else if (key === 'edit') {
      this.panel = 'edit'
    } else if (key === 'export') {
      this.exportSelected()
    } else if (key === 'delete') {
      this.panel = 'delete'
    }
  }

  private async applyEdit(favorite: number, rating100: number): Promise<void> {
    if (this.selected.length === 0) {
      return
    }
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      await api.bulkUpdateStudios(this.selected, favorite, rating100)
      promptAction.showToast({ message: '已更新 ' + this.selected.length.toString() + ' 项' })
      this.exitSelect()
      this.reloadWithSort()
    } catch (e) {
      promptAction.showToast({ message: '更新失败：' + (e as Error).message })
    }
    this.busy = false
  }

  private async doDelete(): Promise<void> {
    if (this.selected.length === 0) {
      return
    }
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      await api.destroyStudios(this.selected)
      promptAction.showToast({ message: '已删除 ' + this.selected.length.toString() + ' 项' })
      this.exitSelect()
      this.reloadWithSort()
    } catch (e) {
      promptAction.showToast({ message: '删除失败：' + (e as Error).message })
    }
    this.busy = false
  }

  private async exportSelected(): Promise<void> {
    if (this.selected.length === 0) {
      return
    }
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const result: string = await api.exportObjects(['STUDIO'], this.selected, true)
      if (result.length === 0) {
        throw new Error('服务端没有返回导出文件')
      }
      const url: string = Exporter.resolveUrl(AppSettings.instance.baseUrl, result)
      const ctx = getContext(this) as common.UIAbilityContext
      const saved: ExportSaveResult = await Exporter.downloadAndSave(ctx, url,
        'stashsift-studios-' + Date.now().toString() + '.zip')
      promptAction.showToast({
        message: saved.ok ? '已保存到：' + saved.path : ('保存失败：' + saved.message)
      })
    } catch (e) {
      promptAction.showToast({ message: '导出失败：' + (e as Error).message })
    }
  }


  @Builder
  flatList() {
    List({ space: 10, scroller: this.scroller }) {
      ForEach(this.items, (item: Studio) => {
        ListItem() {
          Pressable({
            onTap: () => {
              if (this.selectMode) {
                this.toggleSelect(item.id)
                return
              }
              this.openDetail(item.id)
            },
            onLongPress: () => {
              this.startSelect(item.id)
            },
            longPressEnabled: true,
            pressScale: 0.96,
            pressOpacity: 0.8
          }) {
            GlassCard({ style: GlassStyle.THIN, title: item.name, desc: item.details, theme: this.theme }) {
              Row() {
                if (this.selectMode) {
                  SymbolGlyph(this.isSelected(item.id) ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.circle'))
                    .fontSize(18)
                    .fontColor([this.isSelected(item.id) ? this.theme.brandColor : this.theme.textSecondary])
                    .margin({ right: 8 })
                }
                // 短片数（DTO 已有字段，不额外查询）
                Row() {
                  SymbolGlyph($r('sys.symbol.film'))
                    .fontSize(11)
                    .fontColor([this.theme.textSecondary])
                  Text(item.scene_count.toString())
                    .margin({ left: 3 })
                    .fontSize(12)
                    .fontColor(this.theme.textSecondary)
                }
                .alignItems(VerticalAlign.Center)

                // 收藏标记
                if (item.favorite) {
                  SymbolGlyph($r('sys.symbol.star_fill'))
                    .fontSize(11)
                    .fontColor(['#FFFFB700'])
                    .margin({ left: 10 })
                }

                Blank()

                // 评分（未评分不显示 0.0）
                if (item.rating100 > 0) {
                  SymbolGlyph($r('sys.symbol.star_fill'))
                    .fontSize(11)
                    .fontColor(['#FFFFB700'])
                  Text((item.rating100 / 20).toFixed(1))
                    .margin({ left: 2 })
                    .fontSize(12)
                    .fontColor('#FFFFB700')
                } else {
                  Text('—')
                    .fontSize(12)
                    .fontColor(this.theme.textSecondary)
                }
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
            }
          }
        }
      }, (item: Studio) => item.id)

      if (this.loading) {
        ListItem() {
          Text(L10n.translate('加载中…'))
            .fontSize(14)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding(16)
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 12 })
    .onReachEnd(() => {
      this.load()
    })
    .onScrollStop(() => {
      ScrollMemory.save('studioList', this.scroller.currentOffset().yOffset)
    })
  }

  @Builder
  treeList() {
    List({ space: 4, scroller: this.scroller }) {
      if (this.treeError.length > 0) {
        ListItem() {
          Column() {
            Text(this.treeError)
              .fontSize(12)
              .fontColor('#FFE84026')
              .width('100%')
            Pressable({
              onTap: () => {
                this.loadTree()
              },
              haptic: true
            }) {
              Text('重试')
                .fontSize(12).fontColor(this.theme.brandColor)
                .padding({ top: 8, bottom: 8 })
            }
          }
          .width('100%').padding(PAD_PAGE)
          .backgroundColor(this.theme.cardBg).borderRadius(RADIUS_CARD)
        }
      }
      ForEach(this.treeRows, (row: StudioTreeNode) => {
        ListItem() {
          Row() {
            if (row.depth > 0) {
              Row().width(row.depth * 16)
            }
            if (row.hasChildren) {
              Pressable({
                onTap: () => {
                  this.toggleCollapse(row.id)
                },
                haptic: true
              }) {
                SymbolGlyph(this.isCollapsed(row.id)
                  ? $r('sys.symbol.chevron_right') : $r('sys.symbol.chevron_down'))
                  .fontSize(12)
                  .fontColor([this.theme.textSecondary])
                  .padding({ right: 6 })
              }
            } else {
              Row().width(18)
            }
            Text(row.name.length > 0 ? row.name : '—')
              .fontSize(13)
              .fontColor(this.theme.textPrimary)
              .layoutWeight(1)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Row() {
              SymbolGlyph($r('sys.symbol.film'))
                .fontSize(11)
                .fontColor([this.theme.textSecondary])
              Text(row.sceneCount.toString())
                .margin({ left: 3 })
                .fontSize(12)
                .fontColor(this.theme.textSecondary)
              if (row.favorite) {
                SymbolGlyph($r('sys.symbol.star_fill'))
                  .fontSize(11)
                  .fontColor(['#FFFFB700'])
                  .margin({ left: 10 })
              }
            }
            .alignItems(VerticalAlign.Center)
            .margin({ left: 8 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          .padding({ left: 12, right: 12, top: 11, bottom: 11 })
          .backgroundColor(this.theme.cardBg)
          .borderRadius(RADIUS_CARD)
          .border({ width: 1, color: this.theme.cardBorder })
          .onClick(() => {
            this.openDetail(row.id)
          })
        }
      }, (row: StudioTreeNode) => row.id)

      if (this.treeLoading) {
        ListItem() {
          Text(L10n.translate('加载中…'))
            .fontSize(14)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding(16)
        }
      }
      if (!this.treeLoading && this.treeError.length === 0 && this.treeRows.length === 0) {
        ListItem() {
          Text('还没有工作室')
            .fontSize(14)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding(16)
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 12 })
    .onScrollStop(() => {
      ScrollMemory.save('studioList', this.scroller.currentOffset().yOffset)
    })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('工作室'),
        subtitle: '共 ' + (this.treeMode ? this.treeCache.length : this.items.length) + ' 个',
        theme: this.theme,
        style: GlassStyle.REGULAR,
        showSearch: true,
        searchActive: this.searchMode,
        onSearchTap: () => {
          // 一下展开、再一下收起；收起时只有关键词真的变了才重拉
          this.searchMode = !this.searchMode
          if (!this.searchMode) {
            const hadKeyword: boolean = this.keyword.trim().length > 0
            this.keyword = ''
            if (hadKeyword) {
              this.reloadWithSort()
            }
          }
        }
      })

      // 后台静默刷新：有旧数据时只在导航栏下方显示一条细进度条，不整页 Loading
      RefreshBar({ visible: this.refreshing, color: this.theme.brandColor })

      // 排序芯片 / 搜索
      Row() {
        if (this.searchMode) {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(15)
            .fontColor([this.theme.textSecondary])
            .margin({ right: 6 })
          TextInput({ text: this.keyword, placeholder: '搜索工作室名' })
            .layoutWeight(1)
            .fontSize(13)
            .height(30)
            .backgroundColor(Color.Transparent)
            .placeholderColor(this.theme.textSecondary)
            .fontColor(this.theme.textPrimary)
            .onChange((v: string) => {
              this.keyword = v
            })
            .onSubmit(() => {
              if (this.treeMode) {
                // 树视图渲染 treeRows：本地按关键词重排，刷新平铺 items 没有可见效果
                this.rebuildTreeRowsFromCache()
              } else {
                this.reloadWithSort()
              }
            })
          Pressable({
            onTap: () => {
              const hadKeyword: boolean = this.keyword.trim().length > 0
              this.searchMode = false
              this.keyword = ''
              if (hadKeyword) {
                if (this.treeMode) {
                  this.rebuildTreeRowsFromCache()
                } else {
                  this.reloadWithSort()
                }
              }
            },
            haptic: true
          }) {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(14)
              .fontColor([this.theme.textSecondary])
              .padding(6)
          }
        } else {
          if (!this.treeMode) {
            SortBar({
              options: STUDIO_SORTS,
              index: this.sortIndex,
              dirOverride: this.sortDir,
              theme: this.theme,
              onIndexChange: (idx: number) => {
                this.sortIndex = idx
                this.sortDir = ''
                this.reloadWithSort()
              },
              onDirChange: (d: string) => {
                this.sortDir = d
                this.reloadWithSort()
              }
            })
          } else {
            Text('按父子层级展示')
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
          }
          Blank()
          Pressable({
            onTap: () => {
              this.toggleTreeMode()
            },
            haptic: true
          }) {
            Text(this.treeMode ? '平铺列表' : '层级树')
              .fontSize(12)
              .fontColor(this.theme.brandColor)
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ left: GAP_S })
          }
        }
        // 新建入口：搜索态也保留，避免入口被隐藏
        Pressable({
          onTap: () => {
            this.showNew = !this.showNew
            if (!this.showNew) {
              this.newName = ''
            }
          },
          haptic: true
        }) {
          Text(this.showNew ? '收起' : '新建')
            .fontSize(12)
            .fontColor(this.showNew ? this.theme.textSecondary : this.theme.brandColor)
            .backgroundColor(this.theme.chipBg)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .margin({ left: GAP_S })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 8, bottom: 2 })
      Refresh({ refreshing: $$this.pullRefreshing, promptText: '下拉刷新列表' }) {
        if (this.treeMode) {
          this.treeList()
        } else {
          this.flatList()
        }
      }
      .layoutWeight(1)
      .width('100%')
      .onRefreshing(() => {
        this.pullRefresh()
      })

      if (this.selectMode) {
        Column() {
          BatchSelectBar({
            actions: this.batchActions(),
            count: this.selected.length,
            theme: this.theme,
            onAction: (key: string) => {
              this.onBatchAction(key)
            }
          })
        }
        .width('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE, bottom: 10 })
      }

      // 新建面板
      if (this.showNew) {
        Column() {
          Row() {
            Text('新建工作室').fontSize(13).fontWeight(FontWeight.Bold)
              .fontColor(this.theme.brandColor).layoutWeight(1)
            Pressable({
              onTap: () => {
                this.showNew = false
              },
              haptic: true
            }) {
              Text('关闭').fontSize(11).fontColor(this.theme.textSecondary)
            }
          }
          .width('100%')

          Row() {
            TextInput({ text: this.newName, placeholder: '输入工作室名称' })
              .fontSize(13).fontColor(this.theme.textPrimary)
              .placeholderColor(this.theme.textSecondary)
              .backgroundColor(this.theme.chipBg).borderRadius(RADIUS_CHIP)
              .height(40).layoutWeight(1)
              .onChange((v: string) => {
                this.newName = v
              })
            Pressable({
              onTap: () => {
                this.createStudio()
              },
              haptic: true
            }) {
              Text(this.busy ? '创建中…' : '创建')
                .fontSize(12).fontColor(Color.White)
                .backgroundColor(this.theme.brandColor).borderRadius(RADIUS_CHIP)
                .padding({ left: 16, right: 16, top: 9, bottom: 9 })
                .margin({ left: GAP_S })
            }
          }
          .width('100%').margin({ top: GAP_S })
        }
        .width('100%').padding(PAD_PAGE)
        .backgroundColor(this.theme.cardBg)
        .border({ width: { top: 1 }, color: this.theme.cardBorder })
        .backgroundEffect({ radius: 24, saturation: 1.35 })
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 160,
      colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])

    if (this.panel === 'edit') {
      BatchEditSheet({
        count: this.selected.length,
        theme: this.theme,
        busy: this.busy,
        onClose: () => {
          this.panel = ''
        },
        onApply: (favorite: number, rating100: number) => {
          this.applyEdit(favorite, rating100)
        }
      })
    }
    if (this.panel === 'delete') {
      Column() {
        Column() {
          Text('删除 ' + this.selected.length.toString() + ' 项')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.textPrimary)
          Text('删除后不可撤销，确认继续？')
            .fontSize(12)
            .fontColor(this.theme.textSecondary)
            .margin({ top: 8 })
          Row() {
            Button('取消')
              .height(36)
              .fontSize(13)
              .backgroundColor(this.theme.chipBg)
              .fontColor(this.theme.textPrimary)
              .borderRadius(RADIUS_CHIP)
              .layoutWeight(1)
              .onClick(() => {
                this.panel = ''
              })
            Button(this.busy ? '删除中…' : '删除')
              .height(36)
              .fontSize(13)
              .backgroundColor('#FFE84026')
              .fontColor(Color.White)
              .borderRadius(RADIUS_CHIP)
              .layoutWeight(1)
              .margin({ left: 10 })
              .enabled(!this.busy)
              .onClick(() => {
                this.doDelete()
              })
          }
          .width('100%')
          .margin({ top: 16 })
        }
        .width('86%')
        .padding(20)
        .backgroundColor(this.theme.cardBg)
        .borderRadius(16)
        .shadow({ radius: 24, color: this.theme.cardShadow })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#66000000')
      .justifyContent(FlexAlign.Center)
    }
    }
    .width('100%')
    .height('100%')
  }
}