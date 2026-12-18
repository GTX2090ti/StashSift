/**
 * StashSift — 演员列表（头像网格 + 搜索 + 排序 + 无限滚动）
 */
import { router, promptAction } from '@kit.ArkUI'
import { common } from '@kit.AbilityKit'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Performer, PerformerDto } from '../models/Models'
import { AuthImage } from '../components/AuthImage'
import { ScrollMemory } from '../common/ScrollMemory'
import { ListCache } from '../common/ListCache'
import { RefreshBar } from '../components/RefreshBar'
import { GlassNavBar } from '../components/GlassNavBar'
import {
  GlassStyle, GlassTheme, GlassBackdrop,
  currentGlassTheme, currentBackdrop
} from '../common/GlassUtils'
import { layoutFor, columnsTemplate, RADIUS_CARD, RADIUS_CHIP, PAD_PAGE, GAP_M, GAP_S } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { SortBar } from '../components/SortBar'
import { SortOption, PERFORMER_SORTS } from '../common/Sorts'
import { scenesVersion } from '../common/DataVersion'
import { countryText } from '../common/PerformerMetadata'
import { Pressable } from '../components/Pressable'
import { BatchSelectBar, BatchAction } from '../components/BatchSelectBar'
import { BatchEditSheet } from '../components/BatchEditSheet'
import { PickerSheet, PickerItem } from '../components/PickerSheet'
import { Exporter, ExportSaveResult } from '../common/Exporter'

interface PerformerSort {
  label: string
  field: string
}

@Entry
@Component
struct PerformerListPage {
  @State items: Performer[] = []
  /** 下拉刷新中（Refresh 双向绑定） */
  @State pullRefreshing: boolean = false
  /** 后台静默刷新中（顶部细进度条） */
  @State refreshing: boolean = false
  @State loading: boolean = false
  @State hasMore: boolean = true
  @State keyword: string = ''
  @State searchMode: boolean = false
  @State sortIndex: number = 0
  @State sortDir: string = 'ASC'
  @State errorText: string = ''
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0
  @StorageProp('winWidthVp') winW: number = 360
  @State selectMode: boolean = false
  @State selected: string[] = []
  @State panel: string = ''
  @State busy: boolean = false
  @State pickItems: PickerItem[] = []

  private page: number = 1
  private scroller: Scroller = new Scroller()
  private pageSize: number = 48
  /** 统一的刷新入口：同一时刻只允许一个刷新在飞，避免并发重复请求 */
  private inflight: Promise<void> | null = null
  /** 在途期间又收到「排序 / 搜索变了，回第一页重拉」的请求 */
  private reloadQueued: boolean = false
  /** 在途期间又收到普通刷新请求（版本变化 / 下拉 / 重试） */
  private refreshQueued: boolean = false
  /** 跳详情节流标记（防连点重复压栈） */
  private pushing: boolean = false
  private sorts: PerformerSort[] = [
    { label: '名字', field: 'name' },
    { label: '参演数', field: 'scenes_count' },
    { label: '最近更新', field: 'updated_at' },
    { label: '评分', field: 'rating' }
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
    // 先把上一次成功拉到的数据灌进来秒开，再走统一刷新入口：
    // 新鲜就跳过网络，过期就后台静默刷新。
    this.hydrateFromCache()
    ScrollMemory.restore(this.scroller, 'performerList')
    this.refreshCurrent(false)
  }

  /** 用进程内缓存恢复列表与分页位置（缓存里没有就保持空，首屏再转圈） */
  private hydrateFromCache(): void {
    if (ListCache.performersLoaded) {
      this.items = ListCache.performers.slice()
      if (this.items.length > 0) {
        this.page = Math.ceil(this.items.length / this.pageSize) + 1
        this.hasMore = this.items.length % this.pageSize === 0
      }
    }
  }

  /** 当前排序 / 搜索签名：缓存新鲜度判断用 */
  private performersSortKey(): string {
    const sort: SortOption = PERFORMER_SORTS[this.sortIndex]
    return sort.sort + ':' + this.sortDir + ':' + this.keyword.trim()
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
      ListCache.isFresh('performers', scenesVersion(), this.performersSortKey(), ListCache.TTL_MS)) {
      console.info('[PerformerListPage] skip reason=fresh')
      return
    }
    this.refreshing = true
    try {
      await this.softRefresh()
    } finally {
      this.refreshing = false
    }
  }

  /** 上次看到的数据版本号：详情页改名/合并后返回，列表要跟着刷新 */
  private lastVersion: number = scenesVersion()

  onPageShow(): void {
    // 从详情页返回：解锁跳转节流
    this.pushing = false
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
    const v: number = scenesVersion()
    if (v !== this.lastVersion) {
      this.lastVersion = v
      // 编辑保存 / 合并 / 写回后返回：静默替换，不清空，列表才不会回顶
      this.refreshCurrent(false)
    }
  }

  /** 下拉刷新：强制重拉已加载的页（旧列表保留到数据回来） */
  private async pullRefresh(): Promise<void> {
    await this.refreshCurrent(true)
    this.pullRefreshing = false
  }

  /** 只重拉已加载的页并原地替换，保住滚动位置 */
  private async softRefresh(): Promise<void> {
    if (this.loading) {
      return
    }
    this.loading = true
    const version: number = scenesVersion()
    const sortKey: string = this.performersSortKey()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const sort: SortOption = PERFORMER_SORTS[this.sortIndex]
      const pages: number = this.page > 1 ? this.page - 1 : 1
      const out: Performer[] = []
      let fetched: number = 1
      let full: boolean = true
      for (let p = 1; p <= pages; p++) {
        const raw: PerformerDto[] = await api.findPerformersEx(
          p, this.pageSize, this.keyword.trim(), sort.sort, this.sortDir)
        const list: Performer[] = Performer.listFromDto(raw)
        for (let i = 0; i < list.length; i++) {
          out.push(list[i])
        }
        fetched = p
        full = list.length >= this.pageSize
        if (!full) {
          break
        }
      }
      this.items = out
      this.hasMore = full
      this.page = fetched + 1
      this.errorText = ''
      ListCache.putPerformers(this.items, version, sortKey)
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.loading = false
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  private spec(): number {
    // 头像偏竖版，比短片多一列
    const c: number = layoutFor(this.winW).columns + 1
    return c > 6 ? 6 : c
  }

  /** 排序 / 搜索：回到第一页强制重拉；列表不清空，等新数据回来整体替换 */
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

  /** 点卡片进详情：节流，避免连点把同一个详情页压两层 */
  private openDetail(id: string): void {
    if (this.pushing || id.length === 0) {
      return
    }
    this.pushing = true
    router.pushUrl({ url: 'pages/PerformerDetailPage', params: { 'id': id } })
      .catch(() => {
        this.pushing = false
      })
    // 兜底解锁：正常返回时 onPageShow 也会解锁
    setTimeout(() => {
      this.pushing = false
    }, 800)
  }

  private async load(): Promise<void> {
    if (this.loading || this.refreshing || !this.hasMore) {
      return
    }
    this.loading = true
    const version: number = scenesVersion()
    const sortKey: string = this.performersSortKey()
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const sort: SortOption = PERFORMER_SORTS[this.sortIndex]
      const raw: PerformerDto[] = await api.findPerformersEx(
        this.page, this.pageSize, this.keyword.trim(), sort.sort, this.sortDir)
      const list: Performer[] = Performer.listFromDto(raw)
      const merged: Performer[] = this.items.slice()
      for (let i = 0; i < list.length; i++) {
        merged.push(list[i])
      }
      this.items = merged
      this.hasMore = list.length >= this.pageSize
      this.page = this.page + 1
      ListCache.putPerformers(this.items, version, sortKey)
    } catch (e) {
      this.errorText = '加载失败：' + (e as Error).message
    }
    this.loading = false
    this.runQueuedRefresh()
  }

  private metaText(p: Performer): string {
    const parts: string[] = []
    if (p.scene_count > 0) {
      parts.push(p.scene_count.toString() + ' 部')
    }
    if (p.country.length > 0) {
      parts.push(countryText(p.country))
    }
    if (p.rating100 > 0) {
      parts.push('★ ' + (p.rating100 / 20).toFixed(1))
    }
    if (parts.length === 0) {
      return '暂无资料'
    }
    return parts.join(' · ')
  }

  @Builder
  avatarCard(p: Performer) {
    Pressable({
      onTap: () => {
        this.onCardTap(p.id)
      },
      onLongPress: () => {
        this.startSelect(p.id)
      },
      longPressEnabled: true,
      pressScale: 0.96,
      pressOpacity: 0.8
    }) {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          if (p.image_path.length > 0) {
            AuthImage({ rawPath: p.image_path })
          } else {
            Column() {
              Text(p.name.length > 0 ? p.name.substring(0, 1) : '?')
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.textSecondary)
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.theme.chipBg)
          }
        }
        .width('100%')
        .aspectRatio(3 / 4)
        .clip(true)

        if (p.favorite) {
          SymbolGlyph($r('sys.symbol.star_fill'))
            .fontSize(13)
            .fontColor(['#FFFFB700'])
            .backgroundColor('#80000000')
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
            .margin({ right: 5, top: 5 })
        }
        if (this.selectMode) {
          SymbolGlyph(this.isSelected(p.id) ? $r('sys.symbol.checkmark_circle_fill') : $r('sys.symbol.circle'))
            .fontSize(20)
            .fontColor([this.isSelected(p.id) ? this.theme.brandColor : Color.White])
            .backgroundColor('#80000000')
            .borderRadius(10)
            .position({ left: 6, top: 6 })
        }
      }
      .width('100%')

      Column() {
        Text(p.name.length === 0 ? '（无名）' : p.name)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text(this.metaText(p))
          .fontSize(10)
          .fontColor(this.theme.textSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .height(14)
          .margin({ top: 2 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 8, right: 8, top: 6, bottom: 8 })
    }
    .width('100%')
    .backgroundColor(this.theme.cardBg)
    .borderRadius(RADIUS_CARD)
    .border({
      width: this.selectMode && this.isSelected(p.id) ? 2 : 1,
      color: this.selectMode && this.isSelected(p.id) ? this.theme.brandColor : this.theme.cardBorder
    })
    .backgroundEffect({ radius: 20, saturation: 1.35 })
    .clip(true)
    }
  }

  @Builder
  toolRow() {
    Row() {
      if (this.searchMode) {
        // 搜索态：顶栏内联输入框
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(15)
          .fontColor([this.theme.textSecondary])
          .margin({ right: 6 })
        TextInput({ text: this.keyword, placeholder: '搜索演员名' })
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
            this.reload()
          })
        Pressable({
          onTap: () => {
            const hadKeyword: boolean = this.keyword.trim().length > 0
            this.searchMode = false
            this.keyword = ''
            if (hadKeyword) {
              this.reload()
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
        // 排序条（与资料库其他列表同一套组件）
        SortBar({
          options: PERFORMER_SORTS,
          index: this.sortIndex,
          dirOverride: this.sortDir,
          theme: this.theme,
          onIndexChange: (idx: number) => {
            this.sortIndex = idx
            this.sortDir = PERFORMER_SORTS[idx].dir
            this.reload()
          },
          onDirChange: (d: string) => {
            this.sortDir = d
            this.reload()
          }
        })
        Blank().width(GAP_M)

        Text('共 ' + this.items.length.toString() + ' 人')
          .fontSize(12)
          .fontColor(this.theme.textSecondary)
          .layoutWeight(1)

        if (this.keyword.length > 0) {
          Text(this.keyword)
            .fontSize(11)
            .fontColor(this.theme.brandColor)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: 90 })
            .margin({ right: GAP_S })
        }
        // 顶部放大镜图标

      }
    }
    .width('100%')
    .height(40)
    .padding({ left: PAD_PAGE, right: PAD_PAGE })
    .margin({ top: 8, bottom: 6 })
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

  private onCardTap(id: string): void {
    if (this.selectMode) {
      this.toggleSelect(id)
      return
    }
    this.openDetail(id)
  }

  private startSelect(id: string): void {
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
      await api.bulkUpdatePerformers(this.selected, favorite, rating100)
      promptAction.showToast({ message: '已更新 ' + this.selected.length.toString() + ' 项' })
      this.exitSelect()
      this.reload()
    } catch (e) {
      promptAction.showToast({ message: '更新失败：' + (e as Error).message })
    }
    this.busy = false
  }

  private async openMerge(): Promise<void> {
    this.panel = 'merge'
    this.pickItems = []
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const raw: PerformerDto[] = await api.findPerformersEx(1, 100, '', 'name', 'ASC')
      const list: Performer[] = Performer.listFromDto(raw)
      const items: PickerItem[] = []
      for (let i = 0; i < list.length; i++) {
        const p: Performer = list[i]
        if (!this.isSelected(p.id)) {
          items.push(new PickerItem(p.id, p.name, p.scene_count.toString() + ' 部'))
        }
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
      await api.mergePerformers(sources, targetId)
      promptAction.showToast({ message: '已合并 ' + sources.length.toString() + ' 项' })
      this.exitSelect()
      this.reload()
    } catch (e) {
      promptAction.showToast({ message: '合并失败：' + (e as Error).message })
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
      await api.destroyPerformers(this.selected)
      promptAction.showToast({ message: '已删除 ' + this.selected.length.toString() + ' 项' })
      this.exitSelect()
      this.reload()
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
      const result: string = await api.exportObjects(['PERFORMER'], this.selected, true)
      if (result.length === 0) {
        throw new Error('服务端没有返回导出文件')
      }
      const url: string = Exporter.resolveUrl(AppSettings.instance.baseUrl, result)
      const ctx = getContext(this) as common.UIAbilityContext
      const saved: ExportSaveResult = await Exporter.downloadAndSave(ctx, url,
        'stashsift-performers-' + Date.now().toString() + '.zip')
      promptAction.showToast({
        message: saved.ok ? '已保存到：' + saved.path : ('保存失败：' + saved.message)
      })
    } catch (e) {
      promptAction.showToast({ message: '导出失败：' + (e as Error).message })
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('演员'),
        subtitle: this.loading && this.items.length === 0
          ? '加载中…'
          : ('共 ' + this.items.length.toString() + ' 人'),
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
              this.reload()
            }
          }
        }
      })

      // 后台静默刷新：有旧数据时只在导航栏下方显示一条细进度条，不整页 Loading
      RefreshBar({ visible: this.refreshing, color: this.theme.brandColor })

      if (this.errorText.length > 0 && this.items.length > 0) {
        Text(this.errorText)
          .fontSize(11)
          .fontColor('#FFE84026')
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 2, bottom: 2 })
      }

      this.toolRow()

      if (this.errorText.length > 0 && this.items.length === 0) {
        Column() {
          Text(this.errorText).fontSize(13).fontColor('#FFE84026')
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.items.length === 0 && !this.loading) {
        Column() {
          Text(L10n.translate('没有演员')).fontSize(14).fontColor(this.theme.textSecondary)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Refresh({ refreshing: $$this.pullRefreshing, promptText: '下拉刷新列表' }) {
        Grid(this.scroller) {
          ForEach(this.items, (p: Performer) => {
            GridItem() {
              this.avatarCard(p)
            }
          }, (p: Performer) => p.id)

          if (this.loading) {
            GridItem() {
              Row() {
                LoadingProgress().width(20).height(20)
                Text('加载中…').fontSize(12).fontColor(this.theme.textSecondary).margin({ left: 6 })
              }
              .width('100%')
              .height(40)
              .justifyContent(FlexAlign.Center)
            }
            .columnStart(0)
            .columnEnd(this.spec() - 1)
          }
        }
        .onScrollStop(() => {
          ScrollMemory.save('performerList', this.scroller.currentOffset().yOffset)
        })
        .columnsTemplate(columnsTemplate(this.spec()))
        .columnsGap(GAP_S)
        .rowsGap(GAP_S + 2)
        .width('100%')
        .height('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 4, bottom: 24 })
        .scrollBar(BarState.Off)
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
          Text('删除 ' + this.selected.length.toString() + ' 个演员')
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