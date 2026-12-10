/**
 * StashSift — 批量识别（Identify）
 *
 * 让 Stash 在服务端按「刮削器 / stash-box」来源自动匹配短片元数据。
 * 勾选顺序即优先级：提交时按选择先后排成 sources 数组，第一个命中即采用。
 * 识别是服务端后台任务，这里只负责提交并回显任务 id，不轮询整个任务。
 * 页面骨架与扫描页一致（GlassNavBar + GlassCard + 渐变背景 + 文件夹多选弹层）。
 */
import { router, promptAction } from '@kit.ArkUI'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { IdentifySource, FolderOption, ScraperDto, StashBoxSource } from '../models/Models'
import { GlassCard } from '../components/GlassCard'
import { GlassNavBar } from '../components/GlassNavBar'
import { RefreshBar } from '../components/RefreshBar'
import { GlassStyle, GlassTheme, GlassBackdrop, GLASS_THEME_LIGHT, currentGlassTheme, currentBackdrop } from '../common/GlassUtils'
import { PAD_PAGE, GAP_XS, GAP_S, GAP_M, RADIUS_CARD, RADIUS_CHIP } from '../common/Responsive'
import { CacheRegistry } from '../common/CacheRegistry'
import { Pressable } from '../components/Pressable'
import { tapFeedback } from '../common/Haptics'

/** DTO 里可空字符串统一转安全文本 */
function safeText(v: string | undefined): string {
  if (v === undefined || v === null) {
    return ''
  }
  return v as string
}

/** 页面里的可选来源（刮削器 / stash-box 统一形态，key 以 s: / b: 区分） */
class SourceOption {
  key: string = ''
  title: string = ''
  desc: string = ''

  constructor(key: string, title: string, desc: string) {
    this.key = key
    this.title = title
    this.desc = desc
  }
}

/** 批量识别页缓存：进页面先显示上次的来源 / 文件夹 / 勾选，再后台刷新 */
class IdentifyCache {
  static scraperOptions: SourceOption[] = []
  static boxOptions: SourceOption[] = []
  static libraryPaths: FolderOption[] = []
  /** 已选来源 key，数组顺序即匹配优先级 */
  static selectedKeys: string[] = []
  static stamp: number = 0

  static put(scrapers: SourceOption[], boxes: SourceOption[], folders: FolderOption[],
    selectedKeys: string[]): void {
    IdentifyCache.scraperOptions = scrapers.slice()
    IdentifyCache.boxOptions = boxes.slice()
    IdentifyCache.libraryPaths = folders.slice()
    IdentifyCache.selectedKeys = selectedKeys.slice()
    IdentifyCache.stamp = Date.now()
  }

  static putSelection(selectedKeys: string[]): void {
    IdentifyCache.selectedKeys = selectedKeys.slice()
  }

  static clear(): void {
    IdentifyCache.scraperOptions = []
    IdentifyCache.boxOptions = []
    IdentifyCache.libraryPaths = []
    IdentifyCache.selectedKeys = []
    IdentifyCache.stamp = 0
  }
}

CacheRegistry.register((): void => {
  IdentifyCache.clear()
})

/** 来源行：勾选图标 + 名称 + 说明 + 优先级序号 */
@Component
struct IdentifySourceRow {
  @Prop title: string = ''
  @Prop desc: string = ''
  @Prop selected: boolean = false
  @Prop order: number = 0
  @Prop theme: GlassTheme = GLASS_THEME_LIGHT
  onTap: () => void = () => {}

  build() {
    Pressable({
      onTap: () => {
        this.onTap()
      }
    }) {
      Row() {
      SymbolGlyph(this.selected
        ? $r('sys.symbol.checkmark_circle_fill')
        : $r('sys.symbol.circle'))
        .fontSize(20)
        .fontColor([this.selected ? this.theme.brandColor : this.theme.textSecondary])
      Column() {
        Text(this.title)
          .fontSize(14)
          .fontColor(this.theme.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.desc.length > 0) {
          Text(this.desc)
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 10, right: 8 })

      if (this.selected) {
        Text(this.order.toString())
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor(this.theme.brandColor)
          .borderRadius(RADIUS_CHIP)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
      }
    }
    .width('100%')
    .height(52)
    }
  }
}

/** 选项行：标题 + 说明 + 开关 */
@Component
struct IdentifyOptionRow {
  @Prop title: string = ''
  @Prop desc: string = ''
  @Prop isOn: boolean = true
  @Prop theme: GlassTheme = GLASS_THEME_LIGHT
  onChange: (v: boolean) => void = () => {}

  build() {
    Row() {
      Column() {
        Text(this.title)
          .fontSize(14)
          .fontColor(this.theme.textPrimary)
          .width('100%')
        Text(this.desc)
          .fontSize(11)
          .fontColor(this.theme.textSecondary)
          .maxLines(2)
          .width('100%')
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ right: 8 })

      Toggle({ type: ToggleType.Switch, isOn: this.isOn })
        .selectedColor(this.theme.brandColor)
        .onChange((v: boolean) => {
          this.onChange(v)
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }
}

@Entry
@Component
struct IdentifyPage {
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  @State loading: boolean = true
  /** 后台静默刷新中（导航栏下方细进度条） */
  @State refreshing: boolean = false
  @State error: string = ''

  /** 识别范围：true = 全部短片；false = 指定库文件夹 */
  @State scopeAll: boolean = true
  @State libraryPaths: FolderOption[] = []
  @State scopePaths: string[] = []

  @State scraperOptions: SourceOption[] = []
  @State boxOptions: SourceOption[] = []
  /** 已选来源 key，数组顺序即匹配优先级 */
  @State selectedKeys: string[] = []

  @State setCoverImage: boolean = true
  @State setOrganized: boolean = true
  @State skipMultipleMatches: boolean = true
  @State skipSingleNamePerformers: boolean = true

  @State submitting: boolean = false
  @State resultText: string = ''
  @State resultJobId: string = ''

  @State pickerOpen: boolean = false
  @State pickerSelected: string[] = []
  @State pickerQuery: string = ''

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  /** 系统深浅色变化时即时跟随 */
  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  /** 返回本页时刷新主题 */
  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  aboutToAppear(): void {
    // 先把上次成功拉到的来源 / 文件夹 / 勾选灌进来秒开，再后台静默刷新
    if (IdentifyCache.stamp > 0) {
      this.scraperOptions = IdentifyCache.scraperOptions.slice()
      this.boxOptions = IdentifyCache.boxOptions.slice()
      this.libraryPaths = IdentifyCache.libraryPaths.slice()
      this.selectedKeys = IdentifyCache.selectedKeys.slice()
    }
    // 恢复的勾选等 load() 拉到新列表后再按现有来源过滤一次
    this.loading = !this.hasOldData()
    this.load()
  }

  /** 手里是否已有可显示的内容（决定首屏要不要整页加载） */
  private hasOldData(): boolean {
    return this.scraperOptions.length > 0 || this.boxOptions.length > 0 ||
      this.libraryPaths.length > 0
  }

  private api(): StashApi {
    return new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
  }

  /** 读取刮削器、stash-box 与库文件夹；文件夹读取失败不阻塞页面 */
  private async load(): Promise<void> {
    const hadData: boolean = this.hasOldData()
    if (hadData) {
      this.refreshing = true
    } else {
      this.loading = true
    }
    this.error = ''
    try {
      const scrapers: ScraperDto[] = await this.api().scrapers()
      const boxes: StashBoxSource[] = await this.api().stashBoxSources()
      let folders: FolderOption[] = []
      try {
        folders = await this.api().libraryPaths()
      } catch (e) {
        folders = []
      }
      const sOpts: SourceOption[] = []
      for (let i = 0; i < scrapers.length; i++) {
        const d: ScraperDto = scrapers[i]
        const id: string = safeText(d.id)
        if (id.length === 0) {
          continue
        }
        const nm: string = safeText(d.name)
        sOpts.push(new SourceOption('s:' + id, nm.length > 0 ? nm : id, '刮削器 · ' + id))
      }
      const bOpts: SourceOption[] = []
      for (let i = 0; i < boxes.length; i++) {
        const b: StashBoxSource = boxes[i]
        bOpts.push(new SourceOption('b:' + b.endpoint, b.name, b.endpoint))
      }
      this.scraperOptions = sOpts
      this.boxOptions = bOpts
      this.libraryPaths = folders
      // 恢复的勾选只保留当前列表里仍存在的来源（服务端可能删了某个刮削器 / BOX 源）
      const validKeys: string[] = []
      for (let i = 0; i < this.selectedKeys.length; i++) {
        const key: string = this.selectedKeys[i]
        let exists: boolean = false
        for (let k = 0; k < sOpts.length; k++) {
          if (sOpts[k].key === key) {
            exists = true
            break
          }
        }
        if (!exists) {
          for (let k = 0; k < bOpts.length; k++) {
            if (bOpts[k].key === key) {
              exists = true
              break
            }
          }
        }
        if (exists) {
          validKeys.push(key)
        }
      }
      this.selectedKeys = validKeys
      IdentifyCache.put(sOpts, bOpts, folders, validKeys)
    } catch (e) {
      // 有旧内容时不清空三张卡，顶部横幅提示 + 后台重试
      this.error = (e as Error).message
    } finally {
      this.loading = false
      this.refreshing = false
    }
  }

  private hasSourceKey(key: string): boolean {
    return this.selectedKeys.indexOf(key) >= 0
  }

  /** 已选来源的优先级序号（1 开始，0 = 未选） */
  private orderOf(key: string): number {
    const i: number = this.selectedKeys.indexOf(key)
    return i < 0 ? 0 : i + 1
  }

  /** 勾选 / 取消：勾选追加到末尾，取消后后面的序号自动前移 */
  private toggleSource(key: string): void {
    const next: string[] = []
    for (let i = 0; i < this.selectedKeys.length; i++) {
      if (this.selectedKeys[i] !== key) {
        next.push(this.selectedKeys[i])
      }
    }
    if (this.selectedKeys.indexOf(key) < 0) {
      next.push(key)
    }
    this.selectedKeys = next
    IdentifyCache.putSelection(this.selectedKeys)
  }

  private allSourceKeys(): string[] {
    const out: string[] = []
    for (let i = 0; i < this.scraperOptions.length; i++) {
      out.push(this.scraperOptions[i].key)
    }
    for (let i = 0; i < this.boxOptions.length; i++) {
      out.push(this.boxOptions[i].key)
    }
    return out
  }

  private sourceTitle(key: string): string {
    for (let i = 0; i < this.scraperOptions.length; i++) {
      if (this.scraperOptions[i].key === key) {
        return this.scraperOptions[i].title
      }
    }
    for (let i = 0; i < this.boxOptions.length; i++) {
      if (this.boxOptions[i].key === key) {
        return this.boxOptions[i].title
      }
    }
    return key
  }

  /** 按勾选顺序生成 GraphQL sources（顺序即优先级） */
  private buildSources(): IdentifySource[] {
    const out: IdentifySource[] = []
    for (let i = 0; i < this.selectedKeys.length; i++) {
      const key: string = this.selectedKeys[i]
      if (key.startsWith('s:')) {
        out.push(IdentifySource.scraper(key.substring(2)))
      } else if (key.startsWith('b:')) {
        out.push(IdentifySource.box(key.substring(2)))
      }
    }
    return out
  }

  private priorityText(): string {
    const parts: string[] = []
    for (let i = 0; i < this.selectedKeys.length; i++) {
      parts.push((i + 1).toString() + '. ' + this.sourceTitle(this.selectedKeys[i]))
    }
    return parts.join('  ')
  }

  private async submit(): Promise<void> {
    if (this.submitting) {
      return
    }
    const sources: IdentifySource[] = this.buildSources()
    if (sources.length === 0) {
      promptAction.showToast({ message: '请至少选择一个识别来源', duration: 2200 })
      return
    }
    if (!this.scopeAll && this.scopePaths.length === 0) {
      promptAction.showToast({ message: '请选择至少一个文件夹，或改为识别全部', duration: 2200 })
      return
    }
    this.submitting = true
    this.resultText = ''
    this.resultJobId = ''
    try {
      const paths: string[] = this.scopeAll ? [] : this.scopePaths
      const jobId: string = await this.api().identifyScenes(sources, this.setCoverImage,
        this.setOrganized, this.skipMultipleMatches, this.skipSingleNamePerformers, paths)
      this.resultJobId = jobId
      this.resultText = jobId.length > 0
        ? '已在服务端开始识别，任务 ID：' + jobId
        : '已在服务端开始识别'
      promptAction.showToast({ message: '已在服务端开始识别', duration: 2200 })
    } catch (e) {
      const msg: string = (e as Error).message
      this.resultText = '识别失败：' + msg
      promptAction.showToast({ message: '识别失败：' + msg, duration: 3000 })
    }
    this.submitting = false
  }

  /* ---------- 文件夹选择 ---------- */

  private filteredPaths(): FolderOption[] {
    const out: FolderOption[] = []
    const q: string = this.pickerQuery.trim().toLowerCase()
    for (let i = 0; i < this.libraryPaths.length; i++) {
      const f: FolderOption = this.libraryPaths[i]
      if (q.length === 0 || f.path.toLowerCase().indexOf(q) >= 0) {
        out.push(f)
      }
    }
    return out
  }

  private pickerHas(path: string): boolean {
    return this.pickerSelected.indexOf(path) >= 0
  }

  private togglePick(path: string): void {
    const next: string[] = []
    for (let i = 0; i < this.pickerSelected.length; i++) {
      if (this.pickerSelected[i] !== path) {
        next.push(this.pickerSelected[i])
      }
    }
    if (this.pickerSelected.indexOf(path) < 0) {
      next.push(path)
    }
    this.pickerSelected = next
  }

  private pickAll(): void {
    const all: FolderOption[] = this.filteredPaths()
    const next: string[] = this.pickerSelected.slice()
    for (let i = 0; i < all.length; i++) {
      if (next.indexOf(all[i].path) < 0) {
        next.push(all[i].path)
      }
    }
    this.pickerSelected = next
  }

  private openPicker(): void {
    this.pickerSelected = this.scopePaths.slice()
    this.pickerQuery = ''
    this.pickerOpen = true
  }

  private confirmPicker(): void {
    this.scopePaths = this.pickerSelected.slice()
    this.pickerOpen = false
  }

  private removeScopePath(path: string): void {
    const next: string[] = []
    for (let i = 0; i < this.scopePaths.length; i++) {
      if (this.scopePaths[i] !== path) {
        next.push(this.scopePaths[i])
      }
    }
    this.scopePaths = next
  }

  private shortPath(p: string): string {
    return p.length <= 34 ? p : '...' + p.substring(p.length - 31)
  }

  /* ---------- 界面 ---------- */

  @Builder
  scopeCard() {
    Column() {
      GlassCard({
        style: GlassStyle.REGULAR,
        title: '识别范围',
        desc: '按文件名自动匹配元数据；选择文件夹则只识别该目录内的短片。',
        theme: this.theme
      }) {
        Column() {
          Pressable({
            onTap: () => {
              this.scopeAll = true
            },
            haptic: true
          }) {
            Row() {
              SymbolGlyph(this.scopeAll
                ? $r('sys.symbol.checkmark_circle_fill')
                : $r('sys.symbol.circle'))
                .fontSize(20)
                .fontColor([this.scopeAll ? this.theme.brandColor : this.theme.textSecondary])
              Column() {
                Text('全部短片')
                  .fontSize(14)
                  .fontColor(this.theme.textPrimary)
                  .width('100%')
                Text('识别媒体库里的所有短片')
                  .fontSize(11)
                  .fontColor(this.theme.textSecondary)
                  .width('100%')
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .margin({ left: 10 })
            }
            .width('100%')
            .height(52)
          }

          Divider().color(this.theme.divider).margin({ left: 30 })

          Pressable({
            onTap: () => {
              if (this.scopePaths.length === 0) {
                this.openPicker()
              } else {
                this.scopeAll = false
              }
            },
            haptic: true
          }) {
            Row() {
              SymbolGlyph(!this.scopeAll
                ? $r('sys.symbol.checkmark_circle_fill')
                : $r('sys.symbol.circle'))
                .fontSize(20)
                .fontColor([!this.scopeAll ? this.theme.brandColor : this.theme.textSecondary])
              Column() {
                Text('指定库文件夹')
                  .fontSize(14)
                  .fontColor(this.theme.textPrimary)
                  .width('100%')
                Text(this.scopePaths.length > 0
                  ? ('已选 ' + this.scopePaths.length.toString() + ' 个文件夹')
                  : '只识别选中的目录')
                  .fontSize(11)
                  .fontColor(this.theme.textSecondary)
                  .width('100%')
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .margin({ left: 10 })
            }
            .width('100%')
            .height(52)
          }

          if (!this.scopeAll) {
            Column() {
              if (this.scopePaths.length === 0) {
                Text('还没有选择文件夹')
                  .fontSize(11)
                  .fontColor(this.theme.textSecondary)
                  .width('100%')
                  .margin({ top: GAP_S })
              } else {
                ForEach(this.scopePaths, (p: string) => {
                  Row() {
                    SymbolGlyph($r('sys.symbol.folder'))
                      .fontSize(12)
                      .fontColor([this.theme.textSecondary])
                    Text(this.shortPath(p))
                      .fontSize(11)
                      .fontColor(this.theme.textPrimary)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)
                      .margin({ left: 6 })
                    Pressable({
                      onTap: () => {
                        this.removeScopePath(p)
                      },
                      haptic: true
                    }) {
                      SymbolGlyph($r('sys.symbol.xmark'))
                        .fontSize(11)
                        .fontColor([this.theme.textSecondary])
                        .padding(4)
                    }
                  }
                  .width('100%')
                  .padding({ top: 4, bottom: 4 })
                }, (p: string) => p)
              }

              Button('选择文件夹')
                .height(38)
                .width('100%')
                .fontSize(13)
                .fontColor(this.theme.brandColor)
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .margin({ top: GAP_S })
                .onClick(() => {
                  tapFeedback()
                  this.openPicker()
                })
            }
            .width('100%')
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M })
  }

  @Builder
  sourceCard() {
    Column() {
      GlassCard({
        style: GlassStyle.REGULAR,
        title: '识别来源',
        desc: '按勾选顺序匹配，第一个命中即采用（可多选）。',
        theme: this.theme
      }) {
        Column() {
          Row() {
            Text('已选 ' + this.selectedKeys.length.toString() + ' 个来源')
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
            Blank()
            Pressable({
              onTap: () => {
                this.selectedKeys = this.allSourceKeys()
                IdentifyCache.putSelection(this.selectedKeys)
              },
              haptic: true
            }) {
              Text('全选')
                .fontSize(12)
                .fontColor(this.theme.brandColor)
                .padding(6)
            }
            Pressable({
              onTap: () => {
                this.selectedKeys = []
                IdentifyCache.putSelection(this.selectedKeys)
              },
              haptic: true
            }) {
              Text('清空')
                .fontSize(12)
                .fontColor(this.theme.textSecondary)
                .padding(6)
            }
          }
          .width('100%')

          if (this.scraperOptions.length === 0 && this.boxOptions.length === 0) {
            Text('服务器未配置任何刮削器或 Stash-box，请先在 Stash 网页端配置。')
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
              .width('100%')
              .margin({ top: GAP_S })
          } else {
            if (this.scraperOptions.length > 0) {
              Text('刮削器')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.textPrimary)
                .width('100%')
                .margin({ top: GAP_S, bottom: GAP_XS })
              ForEach(this.scraperOptions, (o: SourceOption) => {
                IdentifySourceRow({
                  title: o.title,
                  desc: o.desc,
                  selected: this.hasSourceKey(o.key),
                  order: this.orderOf(o.key),
                  theme: this.theme,
                  onTap: () => {
                    this.toggleSource(o.key)
                  }
                })
              }, (o: SourceOption) => o.key)
            }

            if (this.boxOptions.length > 0) {
              Text('Stash-box')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.theme.textPrimary)
                .width('100%')
                .margin({ top: GAP_M, bottom: GAP_XS })
              ForEach(this.boxOptions, (o: SourceOption) => {
                IdentifySourceRow({
                  title: o.title,
                  desc: o.desc,
                  selected: this.hasSourceKey(o.key),
                  order: this.orderOf(o.key),
                  theme: this.theme,
                  onTap: () => {
                    this.toggleSource(o.key)
                  }
                })
              }, (o: SourceOption) => o.key)
            }

            if (this.selectedKeys.length > 0) {
              Text('匹配顺序：' + this.priorityText())
                .fontSize(11)
                .fontColor(this.theme.brandColor)
                .width('100%')
                .maxLines(3)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .padding(8)
                .margin({ top: GAP_S })
            }
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M })
  }

  @Builder
  optionCard() {
    Column() {
      GlassCard({
        style: GlassStyle.REGULAR,
        title: '识别选项',
        desc: '匹配成功后的默认写入行为。',
        theme: this.theme
      }) {
        Column() {
          IdentifyOptionRow({
            title: '自动设置封面',
            desc: '识别成功后用匹配结果设置封面图',
            isOn: this.setCoverImage,
            theme: this.theme,
            onChange: (v: boolean) => {
              this.setCoverImage = v
            }
          })
          Divider().color(this.theme.divider)
          IdentifyOptionRow({
            title: '标记为已整理',
            desc: '识别成功后把短片标记为已整理（organized）',
            isOn: this.setOrganized,
            theme: this.theme,
            onChange: (v: boolean) => {
              this.setOrganized = v
            }
          })
          Divider().color(this.theme.divider)
          IdentifyOptionRow({
            title: '跳过多个匹配',
            desc: '多个结果同时匹配时跳过，避免写错元数据',
            isOn: this.skipMultipleMatches,
            theme: this.theme,
            onChange: (v: boolean) => {
              this.skipMultipleMatches = v
            }
          })
          Divider().color(this.theme.divider)
          IdentifyOptionRow({
            title: '跳过单名演员',
            desc: '演员只有一个名字时跳过，减少误匹配',
            isOn: this.skipSingleNamePerformers,
            theme: this.theme,
            onChange: (v: boolean) => {
              this.skipSingleNamePerformers = v
            }
          })

          Button(this.submitting ? '提交中…' : '开始批量识别')
            .width('100%')
            .height(46)
            .fontSize(15)
            .fontColor(this.submitting ? this.theme.textSecondary : Color.White)
            .backgroundColor(this.submitting ? this.theme.chipBg : this.theme.brandColor)
            .borderRadius(12)
            .margin({ top: GAP_M })
            .enabled(!this.submitting)
            .onClick(() => {
              tapFeedback()
              this.submit()
            })

          Text('识别在 Stash 后台任务中运行，提交后可在「任务队列」查看进度。')
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .margin({ top: GAP_S })
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M })
  }

  @Builder
  resultCard() {
    Column() {
      GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
        Column() {
          Row() {
            SymbolGlyph(this.resultJobId.length > 0
              ? $r('sys.symbol.checkmark_circle_fill')
              : $r('sys.symbol.info_circle'))
              .fontSize(20)
              .fontColor([this.resultJobId.length > 0 ? this.theme.brandColor : this.theme.textSecondary])
            Text(this.resultText)
              .fontSize(12)
              .fontColor(this.theme.textPrimary)
              .layoutWeight(1)
              .margin({ left: 8 })
          }
          .width('100%')

          if (this.resultJobId.length > 0) {
            Row() {
              Button('查看任务队列')
                .height(36)
                .fontSize(12)
                .fontColor(this.theme.brandColor)
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .onClick(() => {
                  tapFeedback()
                  router.pushUrl({ url: 'pages/StashTasksPage' })
                })
              Blank()
            }
            .width('100%')
            .margin({ top: GAP_S })
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M })
  }

  @Builder
  loadingCard() {
    Column() {
      GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
        Row() {
          LoadingProgress().width(20).height(20)
          Text('正在读取服务器配置…')
            .fontSize(13)
            .fontColor(this.theme.textSecondary)
            .margin({ left: 10 })
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M })
  }

  @Builder
  errorCard() {
    Column() {
      GlassCard({ style: GlassStyle.THIN, title: '读取失败', theme: this.theme }) {
        Column() {
          Text(this.error)
            .fontSize(12)
            .fontColor(this.theme.textSecondary)
            .width('100%')
          Button('重试')
            .height(38)
            .fontSize(13)
            .fontColor(Color.White)
            .backgroundColor(this.theme.brandColor)
            .borderRadius(RADIUS_CHIP)
            .margin({ top: GAP_S })
            .onClick(() => {
              tapFeedback()
              this.load()
            })
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M })
  }

  @Builder
  folderPicker() {
    Column() {
      Column() {
        Row() {
          Text('选择识别文件夹（可多选）')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.theme.textPrimary)
            .layoutWeight(1)
          Pressable({
            onTap: () => {
              this.pickerOpen = false
            },
            haptic: true
          }) {
            Text('关闭')
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
          }
        }
        .width('100%')

        TextInput({ text: this.pickerQuery, placeholder: '搜索文件夹' })
          .fontSize(12)
          .fontColor(this.theme.textPrimary)
          .placeholderColor(this.theme.textSecondary)
          .backgroundColor(this.theme.chipBg)
          .borderRadius(RADIUS_CHIP)
          .height(38)
          .width('100%')
          .margin({ top: GAP_S })
          .onChange((v: string) => {
            this.pickerQuery = v
          })

        Row() {
          Pressable({
            onTap: () => {
              this.pickAll()
            },
            haptic: true
          }) {
            Text('全选')
              .fontSize(12)
              .fontColor(this.theme.brandColor)
          }
          Pressable({
            onTap: () => {
              this.pickerSelected = []
            },
            haptic: true
          }) {
            Text('清空')
              .fontSize(12)
              .fontColor(this.theme.brandColor)
              .margin({ left: 16 })
          }
          Blank()
          Text('已选 ' + this.pickerSelected.length.toString() + ' 个')
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .margin({ top: GAP_S })

        Divider().color(this.theme.divider).margin({ top: GAP_S })

        List() {
          ForEach(this.filteredPaths(), (f: FolderOption) => {
            ListItem() {
              Pressable({
                onTap: () => {
                  this.togglePick(f.path)
                }
              }) {
                Row() {
                  SymbolGlyph(this.pickerHas(f.path)
                    ? $r('sys.symbol.checkmark_circle_fill')
                    : $r('sys.symbol.circle'))
                    .fontSize(19)
                    .fontColor([this.pickerHas(f.path) ? this.theme.brandColor : this.theme.textSecondary])
                  Text(this.shortPath(f.path))
                    .fontSize(11)
                    .fontColor(this.pickerHas(f.path) ? this.theme.brandColor : this.theme.textPrimary)
                    .layoutWeight(1)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ left: 8 })
                }
                .width('100%')
                .padding({ top: 8, bottom: 8 })
              }
            }
          }, (f: FolderOption) => f.path)
        }
        .layoutWeight(1)
        .width('100%')
        .margin({ top: GAP_S })
        .scrollBar(BarState.Off)

        Button('确定（' + this.pickerSelected.length.toString() + ' 个）')
          .width('100%')
          .height(46)
          .fontSize(15)
          .fontColor(Color.White)
          .backgroundColor(this.theme.brandColor)
          .borderRadius(12)
          .margin({ top: GAP_S })
          .onClick(() => {
            tapFeedback()
            this.confirmPicker()
          })
      }
      .width('90%')
      .height('72%')
      .padding(PAD_PAGE)
      .backgroundColor(this.theme.cardBg)
      .borderRadius(RADIUS_CARD)
      .border({ width: 1, color: this.theme.cardBorder })
      .backgroundEffect({ radius: 30, saturation: 1.35 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#99000000')
    .onClick(() => {
      this.pickerOpen = false
    })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      Column() {
        GlassNavBar({
          title: '批量识别',
          subtitle: '按来源顺序自动匹配短片元数据',
          theme: this.theme,
          style: GlassStyle.REGULAR
        })

        // 后台静默刷新：有旧数据时只在导航栏下方显示一条细进度条，不整页 Loading
        RefreshBar({ visible: this.refreshing, color: this.theme.brandColor })

        Scroll() {
          Column() {
            if (this.loading) {
              this.loadingCard()
            } else if (this.error.length > 0 && !this.hasOldData()) {
              this.errorCard()
            } else {
              // 有旧数据时刷新失败：三张卡照常显示，顶部给一句提示 + 后台重试
              if (this.error.length > 0) {
                Row() {
                  Text('刷新失败：' + this.error)
                    .fontSize(11)
                    .fontColor('#FFE84026')
                    .layoutWeight(1)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Pressable({
                    onTap: () => {
                      this.load()
                    },
                    haptic: true
                  }) {
                    Text('重试')
                      .fontSize(11)
                      .fontColor(this.theme.brandColor)
                      .padding(6)
                  }
                }
                .width('100%')
                .padding({ left: 12, right: 4, top: 8, bottom: 8 })
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .margin({ bottom: GAP_S })
              }
              this.scopeCard()
              this.sourceCard()
              this.optionCard()
              if (this.resultText.length > 0) {
                this.resultCard()
              }
            }
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 12, bottom: 24 })
        }
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .linearGradient({
        angle: 160,
        colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]]
      })
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])

      if (this.pickerOpen) {
        this.folderPicker()
      }
    }
    .width('100%')
    .height('100%')
  }
}
