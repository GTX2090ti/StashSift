/**
 * StashSift — 标签列表（ArkTS 原生）
 *
 * v1.0.7：顶栏下方加「新建标签」入口（createTag），成功后刷新列表并提示。
 */
import { common } from '@kit.AbilityKit'
import { router, promptAction } from '@kit.ArkUI'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Tag, TagDto } from '../models/Models'
import { GlassCard } from '../components/GlassCard'
import { ScrollMemory } from '../common/ScrollMemory'
import { ListCache } from '../common/ListCache'
import { RefreshBar } from '../components/RefreshBar'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassStyle, GlassTheme, GLASS_THEME_LIGHT, GlassBackdrop, currentGlassTheme, currentBackdrop, buildMaterial } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import { SortBar } from '../components/SortBar'
import { SortOption, TAG_SORTS, buildSortMenu } from '../common/Sorts'
import { RADIUS_CHIP, PAD_PAGE, GAP_S } from '../common/Responsive'
import { bumpScenes, scenesVersion } from '../common/DataVersion'
import { PickItem, PickCache } from '../common/OptionCache'
import { Pressable } from '../components/Pressable'
import { BatchSelectBar, BatchAction } from '../components/BatchSelectBar'
import { BatchEditSheet } from '../components/BatchEditSheet'
import { PickerSheet, PickerItem } from '../components/PickerSheet'
import { Exporter, ExportSaveResult } from '../common/Exporter'

@Entry
@Component
struct TagsPage {
  @State items: Tag[] = []
  /** 下拉刷新中（Refresh 双向绑定） */
  @State pullRefreshing: boolean = false
  /** 后台静默刷新中（顶部细进度条） */
  @State refreshing: boolean = false
  @State sortIndex: number = 0
  @State sortDir: string = ''
  @State searchMode: boolean = false
  @State keyword: string = ''
  @State loading: boolean = false
  @State hasMore: boolean = true
  @State toast: string = ''
  // ── 新建标签面板 ──
  @State newMode: boolean = false
  @State newName: string = ''
  @State newBusy: boolean = false
  private page: number = 1
  private scroller: Scroller = new Scroller()
  /** 上次看到的短片数据版本号，用于从详情页返回时判断是否需要刷新 */
  private lastVersion: number = 0
  /** 统一的刷新入口：同一时刻只允许一个刷新在飞，避免并发重复请求 */
  private inflight: Promise<void> | null = null
  /** 在途期间又收到「排序 / 搜索变了，回第一页重拉」的请求 */
  private reloadQueued: boolean = false
  /** 在途期间又收到普通刷新请求（版本变化 / 下拉 / 重试） */
  private refreshQueued: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State selectMode: boolean = false
  @State selected: string[] = []
  @State panel: string = ''
  @State busy: boolean = false
  @State pickItems: PickerItem[] = []
  @State bd: GlassBackdrop = currentBackdrop()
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
    this.lastVersion = scenesVersion()
    // 先把上一次成功拉到的数据灌进来秒开，再走统一刷新入口：
    // 新鲜就跳过网络，过期就后台静默刷新。
    this.hydrateFromCache()
    ScrollMemory.restore(this.scroller, 'tagList')
    this.refreshCurrent(false)
  }

  /** 用进程内缓存恢复列表与分页位置（缓存里没有就保持空，首屏再转圈） */
  private hydrateFromCache(): void {
    if (ListCache.tagsLoaded) {
      this.items = ListCache.tags.slice()
      if (this.items.length > 0) {
        this.page = Math.ceil(this.items.length / 120) + 1
        this.hasMore = this.items.length % 120 === 0
      }
    }
  }

  /** 当前排序 / 搜索签名：缓存新鲜度判断用 */
  private tagsSortKey(): string {
    const so: SortOption = TAG_SORTS[this.sortIndex]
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
      ListCache.isFresh('tags', scenesVersion(), this.tagsSortKey(), ListCache.TTL_MS)) {
      console.info('[TagsPage] skip reason=fresh')
      return
    }
    this.refreshing = true
    try {
      await this.softRefresh()
    } finally {
      this.refreshing = false
    }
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

  private async load(): Promise<void> {
    if (this.loading || this.refreshing || !this.hasMore) {
      return
    }
    this.loading = true
    const version: number = scenesVersion()
    const sortKey: string = this.tagsSortKey()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const so: SortOption = TAG_SORTS[this.sortIndex]
      const dir: string = this.sortDir.length > 0 ? this.sortDir : so.dir
      const raw: TagDto[] = await api.findTags(this.page, 120, so.sort, dir, this.keyword.trim())
      const list: Tag[] = []
      for (let i = 0; i < raw.length; i++) {
        list.push(Tag.fromDto(raw[i]))
      }
      const merged: Tag[] = this.items.slice()
      for (let i = 0; i < list.length; i++) {
        merged.push(list[i])
      }
      this.items = merged
      this.hasMore = list.length === 120
      this.page = this.page + 1
      ListCache.putTags(this.items, version, sortKey)
    } catch (e) {
      console.error('[TagsPage] ' + (e as Error).message)
    }
    this.loading = false
    this.runQueuedRefresh()
  }

  /** 统一提示：系统 Toast + 记录到状态 */
  private say(msg: string): void {
    this.toast = msg
    try {
      promptAction.showToast({ message: msg, duration: 2000 })
    } catch (e) {
      // Toast 不可用时仅记录状态
    }
  }

  /* ---------------- 新建标签 ---------------- */

  private canCreate(): boolean {
    return this.newName.trim().length > 0
  }

  private toggleNew(): void {
    this.newMode = !this.newMode
    this.newName = ''
  }

  private async createTagNow(): Promise<void> {
    if (this.newBusy) {
      return
    }
    const nm: string = this.newName.trim()
    if (nm.length === 0) {
      this.say('请输入标签名称')
      return
    }
    this.newBusy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const id: string = await api.createTag(nm)
      if (id.length > 0) {
        // 让详情页的「父标签 / 标签」选择器缓存也能看到新标签。
        // 注意：缓存为空时不能追加，否则 loadOptions 会把这条当成「已缓存的全量」，
        // 之后所有选择器都只剩这一个候选；留空让它下次重新拉取即可。
        if (PickCache.tags.length > 0) {
          PickCache.tags = PickCache.tags.concat([new PickItem(id, nm)])
        }
        this.newMode = false
        this.newName = ''
        this.say('已新建标签：' + nm)
        bumpScenes()
        this.lastVersion = scenesVersion()
        this.reloadWithSort()
      } else {
        this.say('新建失败：服务端未返回 id')
      }
    } catch (e) {
      // 服务端原因（如同名标签已存在）原样透出
      this.say('新建失败：' + (e as Error).message)
    }
    this.newBusy = false
  }

  @Builder
  newPanel() {
    Column() {
      Row() {
        Text('新建标签').fontSize(12).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.brandColor).layoutWeight(1)
        Pressable({
          onTap: () => {
            this.newMode = false
            this.newName = ''
          },
          haptic: true
        }) {
          Text('关闭')
            .fontSize(11).fontColor(this.theme.textSecondary)
        }
      }
      .width('100%')

      Row() {
        TextInput({ text: this.newName, placeholder: '标签名称' })
          .fontSize(12).fontColor(this.theme.textPrimary)
          .placeholderColor(this.theme.textSecondary)
          .backgroundColor(this.theme.cardBg).borderRadius(RADIUS_CHIP)
          .height(36).layoutWeight(1)
          .onChange((v: string) => {
            this.newName = v
          })
          .onSubmit(() => {
            this.createTagNow()
          })
        Pressable({
          onTap: () => {
            this.createTagNow()
          },
          haptic: true
        }) {
          Text(this.newBusy ? '创建中…' : '创建')
            .fontSize(11)
            .fontColor(this.canCreate() ? Color.White : this.theme.textSecondary)
            .backgroundColor(this.canCreate() ? this.theme.brandColor : this.theme.cardBg)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .margin({ left: GAP_S })
        }
      }
      .width('100%').margin({ top: GAP_S })

      if (!this.canCreate()) {
        Text('名称为空，先输入再创建').fontSize(10)
          .fontColor(this.theme.textSecondary)
          .width('100%').margin({ top: 4 })
      }
    }
    .width('100%').padding(GAP_S + 2)
    .backgroundColor(this.theme.chipBg)
    .borderRadius(RADIUS_CHIP)
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  /** 系统深浅色变化时即时跟随 */
  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }
  /** 返回本页时刷新主题（设置页切换外观后立即生效），并补刷被编辑/合并过的标签 */
  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
    const v: number = scenesVersion()
    if (v !== this.lastVersion) {
      this.lastVersion = v
      // 标签被编辑/合并后返回：静默替换，不清空，列表才不会回顶
      this.refreshCurrent(false)
    }
  }

  /** 下拉刷新：强制重拉已加载的页（旧列表保留到数据回来） */
  private async pullRefresh(): Promise<void> {
    await this.refreshCurrent(true)
    this.pullRefreshing = false
  }

  /** 只重拉已加载的页并原地替换，保住滚动位置；返回是否成功 */
  private async softRefresh(): Promise<boolean> {
    if (this.loading) {
      return false
    }
    this.loading = true
    const version: number = scenesVersion()
    const sortKey: string = this.tagsSortKey()
    let ok: boolean = false
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const so: SortOption = TAG_SORTS[this.sortIndex]
      const dir: string = this.sortDir.length > 0 ? this.sortDir : so.dir
      const pages: number = this.page > 1 ? this.page - 1 : 1
      const out: Tag[] = []
      let fetched: number = 1
      let full: boolean = true
      for (let p = 1; p <= pages; p++) {
        const raw: TagDto[] = await api.findTags(p, 120, so.sort, dir, this.keyword.trim())
        for (let i = 0; i < raw.length; i++) {
          out.push(Tag.fromDto(raw[i]))
        }
        fetched = p
        full = raw.length === 120
        if (!full) {
          break
        }
      }
      this.items = out
      this.hasMore = full
      this.page = fetched + 1
      ok = true
      ListCache.putTags(this.items, version, sortKey)
    } catch (e) {
      console.error('[TagsPage] softRefresh ' + (e as Error).message)
      this.say('刷新失败：' + (e as Error).message)
    }
    this.loading = false
    return ok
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
      new BatchAction('merge', '合并', this.selected.length >= 2),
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
    } else if (key === 'merge') {
      this.openMerge()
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
      await api.bulkUpdateTags(this.selected, favorite, -1)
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
      await api.destroyTags(this.selected)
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
      const result: string = await api.exportObjects(['TAG'], this.selected, true)
      if (result.length === 0) {
        throw new Error('服务端没有返回导出文件')
      }
      const url: string = Exporter.resolveUrl(AppSettings.instance.baseUrl, result)
      const ctx = getContext(this) as common.UIAbilityContext
      const saved: ExportSaveResult = await Exporter.downloadAndSave(ctx, url,
        'stashsift-tags-' + Date.now().toString() + '.zip')
      promptAction.showToast({
        message: saved.ok ? '已保存到：' + saved.path : ('保存失败：' + saved.message)
      })
    } catch (e) {
      promptAction.showToast({ message: '导出失败：' + (e as Error).message })
    }
  }

  private async openMerge(): Promise<void> {
    this.panel = 'merge'
    this.pickItems = []
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const raw: TagDto[] = await api.findTags(1, 100, 'name', 'ASC', '')
      const items: PickerItem[] = []
      for (let i = 0; i < raw.length; i++) {
        const d: TagDto = raw[i]
        const id: string = d.id === undefined || d.id === null ? '' : d.id
        if (id.length === 0 || this.isSelected(id)) {
          continue
        }
        const name: string = d.name === undefined || d.name === null ? '' : d.name
        const cnt: number = d.scene_count === undefined || d.scene_count === null ? 0 : d.scene_count
        items.push(new PickerItem(id, name, cnt.toString() + ' 部'))
      }
      this.pickItems = items
    } catch (e) {
      promptAction.showToast({ message: '加载候选失败：' + (e as Error).message })
      this.panel = ''
    }
  }

  private async applyMerge(targetId: string): Promise<void> {
    const sources: string[] = []
    for (let i = 0; i < this.selected.length; i++) {
      if (this.selected[i] !== targetId) {
        sources.push(this.selected[i])
      }
    }
    if (sources.length === 0) {
      promptAction.showToast({ message: '请选择另一个目标' })
      return
    }
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      await api.mergeTags(sources, targetId)
      promptAction.showToast({ message: '已合并 ' + sources.length.toString() + ' 项' })
      this.exitSelect()
      this.reloadWithSort()
    } catch (e) {
      promptAction.showToast({ message: '合并失败：' + (e as Error).message })
    }
    this.busy = false
  }


  build() {
    Stack({ alignContent: Alignment.Bottom }) {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('标签'),
        subtitle: '共 ' + this.items.length + ' 个',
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

      Row() {
        if (this.searchMode) {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(15)
            .fontColor([this.theme.textSecondary])
            .margin({ right: 6 })
          TextInput({ text: this.keyword, placeholder: '搜索标签名' })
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
              this.reloadWithSort()
            })
          Pressable({
            onTap: () => {
              const hadKeyword: boolean = this.keyword.trim().length > 0
              this.searchMode = false
              this.keyword = ''
              if (hadKeyword) {
                this.reloadWithSort()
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
          SortBar({
            options: TAG_SORTS,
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
          Blank()
        }
        // 新建标签入口（文字按钮，避免用不确定的图标）
        Pressable({
          onTap: () => {
            this.toggleNew()
          },
          haptic: true
        }) {
          Text(this.newMode ? '收起' : '新建')
            .fontSize(12)
            .fontColor(this.newMode ? this.theme.textSecondary : this.theme.brandColor)
            .backgroundColor(this.theme.chipBg)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .margin({ left: GAP_S })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 8, bottom: 2 })

      if (this.newMode) {
        Column() {
          this.newPanel()
        }
        .width('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 6 })
      }

      Refresh({ refreshing: $$this.pullRefreshing, promptText: '下拉刷新列表' }) {
      List({ space: 8, scroller: this.scroller }) {
        ForEach(this.items, (item: Tag) => {
          ListItem() {
            Pressable({
              onTap: () => {
                if (this.selectMode) {
                  this.toggleSelect(item.id)
                  return
                }
                router.pushUrl({ url: 'pages/TagDetailPage', params: { 'id': item.id } })
              },
              onLongPress: () => {
                this.startSelect(item.id)
              },
              longPressEnabled: true,
              pressScale: 0.96,
              pressOpacity: 0.8
            }) {
              GlassCard({ style: GlassStyle.ULTRA_THIN, title: item.name, theme: this.theme }) {
                Row() {
                  if (this.selectMode) {
                    SymbolGlyph(this.isSelected(item.id) ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.circle'))
                      .fontSize(18)
                      .fontColor([this.isSelected(item.id) ? this.theme.brandColor : this.theme.textSecondary])
                      .margin({ right: 8 })
                  }
                  Text(item.scene_count.toString() + ' 部短片')
                    .fontSize(12)
                    .fontColor(this.theme.textSecondary)
                    .layoutWeight(1)
                  if (item.favorite) {
                    SymbolGlyph($r('sys.symbol.star_fill'))
                      .fontSize(13)
                      .fontColor(['#FFFFB700'])
                      .margin({ right: 6 })
                  }
                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize(10)
                    .fontColor([this.theme.textSecondary])
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
              }
            }
          }
        }, (item: Tag) => item.id)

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
        ScrollMemory.save('tagList', this.scroller.currentOffset().yOffset)
      })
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
        allowRating: false,
        onClose: () => {
          this.panel = ''
        },
        onApply: (favorite: number, rating100: number) => {
          this.applyEdit(favorite, rating100)
        }
      })
    }
    if (this.panel === 'merge') {
      Column() {
        PickerSheet({
          title: L10n.translate('合并到'),
          items: this.pickItems,
          theme: this.theme,
          confirming: this.busy,
          onClose: () => {
            this.panel = ''
          },
          onConfirm: (id: string) => {
            this.applyMerge(id)
          }
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#66000000')
      .justifyContent(FlexAlign.End)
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
