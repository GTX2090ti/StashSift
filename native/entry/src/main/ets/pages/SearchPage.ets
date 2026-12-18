/**
 * StashSift — 全局搜索
 *
 * 一次查询五类实体（短片 / 演员 / 工作室 / 标签 / 合集），分组展示前 5 条。
 * 输入防抖 300ms；空输入时显示搜索历史（最近 10 条）。
 */
import { router } from '@kit.ArkUI'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Scene, Performer, Studio, Tag, SceneDto, PerformerDto, StudioDto, TagDto, GroupDto } from '../models/Models'
import { AuthImage } from '../components/AuthImage'
import { GlassNavBar } from '../components/GlassNavBar'
import { Pressable } from '../components/Pressable'
import {
  GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop
} from '../common/GlassUtils'
import { PAD_PAGE, RADIUS_CARD, RADIUS_CHIP, GAP_M, GAP_S } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { tapFeedback } from '../common/Haptics'

const HISTORY_KEY: string = 'search_history'

@Entry
@Component
struct SearchPage {
  @State query: string = ''
  @State loading: boolean = false
  @State searched: boolean = false
  @State errorText: string = ''
  @State scenes: Scene[] = []
  @State performers: Performer[] = []
  @State studios: Studio[] = []
  @State tags: Tag[] = []
  @State groups: GroupDto[] = []
  @State history: string[] = []
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0
  private timer: number = -1

  aboutToAppear(): void {
    this.loadHistory()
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

  private async loadHistory(): Promise<void> {
    try {
      const raw: string = await AppSettings.instance.getString(HISTORY_KEY, '[]')
      const arr: Object = JSON.parse(raw)
      const list: string[] = arr as string[]
      this.history = list
    } catch (e) {
      this.history = []
    }
  }

  private async remember(text: string): Promise<void> {
    const q: string = text.trim()
    if (q.length === 0) {
      return
    }
    const next: string[] = [q]
    for (let i = 0; i < this.history.length; i++) {
      if (this.history[i] !== q && next.length < 10) {
        next.push(this.history[i])
      }
    }
    this.history = next
    await AppSettings.instance.setString(HISTORY_KEY, JSON.stringify(next))
  }

  private async clearHistory(): Promise<void> {
    this.history = []
    await AppSettings.instance.setString(HISTORY_KEY, '[]')
  }

  private onChange(v: string): void {
    this.query = v
    if (this.timer >= 0) {
      clearTimeout(this.timer)
      this.timer = -1
    }
    if (v.trim().length === 0) {
      this.clearResults()
      return
    }
    this.timer = setTimeout(() => {
      this.timer = -1
      this.runSearch()
    }, 300)
  }

  private clearResults(): void {
    this.scenes = []
    this.performers = []
    this.studios = []
    this.tags = []
    this.groups = []
    this.searched = false
    this.errorText = ''
    this.loading = false
  }

  private async runSearch(): Promise<void> {
    const q: string = this.query.trim()
    if (q.length === 0) {
      return
    }
    this.loading = true
    this.errorText = ''
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const sceneRaw: SceneDto[] = await api.findScenesAdvanced(1, 5, q, 'date', 'DESC', false)
      const performerRaw: PerformerDto[] = await api.findPerformersEx(1, 5, q, 'name', 'ASC')
      const studioRaw: StudioDto[] = await api.findStudios(1, 5, 'name', 'ASC', q)
      const tagRaw: TagDto[] = await api.findTags(1, 5, 'name', 'ASC', q)
      const groupRaw: GroupDto[] = await api.findGroupsRich(1, 5, 'name', 'ASC', q)
      if (this.query.trim() !== q) {
        this.loading = false
        return
      }
      this.scenes = Scene.listFromDto(sceneRaw)
      this.performers = Performer.listFromDto(performerRaw)
      this.studios = Studio.listFromDto(studioRaw)
      const tags: Tag[] = []
      for (let i = 0; i < tagRaw.length; i++) {
        tags.push(Tag.fromDto(tagRaw[i]))
      }
      this.tags = tags
      this.groups = groupRaw
      this.searched = true
    } catch (e) {
      this.errorText = '搜索失败：' + (e as Error).message
    }
    this.loading = false
  }

  private groupId(g: GroupDto): string {
    return g.id === undefined || g.id === null ? '' : g.id
  }

  private groupName(g: GroupDto): string {
    return g.name === undefined || g.name === null ? '' : g.name
  }

  private groupSub(g: GroupDto): string {
    const count: number = g.scene_count === undefined || g.scene_count === null ? 0 : g.scene_count
    return count > 0 ? count.toString() + ' 部' : '合集'
  }

  private totalCount(): number {
    return this.scenes.length + this.performers.length + this.studios.length +
      this.tags.length + this.groups.length
  }

  private async openAll(url: string): Promise<void> {
    await this.remember(this.query)
    router.pushUrl({ url: url, params: { 'keyword': this.query.trim() } })
  }

  private sceneTitle(s: Scene): string {
    return s.title.length > 0 ? s.title : '（无标题）'
  }

  private sceneSub(s: Scene): string {
    const parts: string[] = []
    for (let i = 0; i < s.studioNames.length; i++) {
      parts.push(s.studioNames[i])
    }
    for (let i = 0; i < s.performerNames.length; i++) {
      parts.push(s.performerNames[i])
    }
    return parts.length > 0 ? parts.join(' · ') : '短片'
  }

  @Builder
  sectionHeader(title: string, count: number, url: string) {
    Row() {
      Text(title + ' · ' + count.toString())
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.textPrimary)
      Blank()
      if (count > 0) {
        Pressable({
          onTap: () => {
            this.openAll(url)
          },
          haptic: true
        }) {
          Text(L10n.translate('查看全部 ›'))
            .fontSize(12)
            .fontColor(this.theme.brandColor)
            .padding({ left: 8, top: 4, bottom: 4 })
        }
      }
    }
    .width('100%')
    .margin({ top: 14, bottom: 6 })
  }

  @Builder
  imageRow(id: string, title: string, subtitle: string, image: string, route: string) {
    Pressable({
      onTap: () => {
        this.remember(this.query)
        router.pushUrl({ url: route, params: { 'id': id } })
      },
      haptic: true
    }) {
      Row() {
        if (image.length > 0) {
          AuthImage({ rawPath: image })
            .width(52)
            .height(66)
            .borderRadius(8)
            .clip(true)
        } else {
          Text(title.length > 0 ? title.substring(0, 1) : '?')
            .fontSize(18)
            .fontColor(this.theme.textSecondary)
            .width(52)
            .height(66)
            .textAlign(TextAlign.Center)
            .backgroundColor(this.theme.chipBg)
            .borderRadius(8)
        }
        Column() {
          Text(title)
            .fontSize(13)
            .fontColor(this.theme.textPrimary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          Text(subtitle)
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .padding({ left: GAP_M })
      }
      .width('100%')
      .padding({ top: 8, bottom: 8, left: GAP_M, right: GAP_M })
      .backgroundColor(this.theme.cardBg)
      .borderRadius(RADIUS_CARD)
      .border({ width: 1, color: this.theme.cardBorder })
      .margin({ bottom: 6 })
    }
  }

  @Builder
  textRow(id: string, title: string, subtitle: string, route: string) {
    Pressable({
      onTap: () => {
        this.remember(this.query)
        router.pushUrl({ url: route, params: { 'id': id } })
      },
      haptic: true
    }) {
      Row() {
        Column() {
          Text(title)
            .fontSize(13)
            .fontColor(this.theme.textPrimary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          if (subtitle.length > 0) {
            Text(subtitle)
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .maxLines(1)
              .width('100%')
              .margin({ top: 3 })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(10)
          .fontColor([this.theme.textSecondary])
      }
      .width('100%')
      .padding({ left: GAP_M, right: GAP_M, top: 10, bottom: 10 })
      .backgroundColor(this.theme.cardBg)
      .borderRadius(RADIUS_CARD)
      .border({ width: 1, color: this.theme.cardBorder })
      .margin({ bottom: 6 })
    }
  }

  @Builder
  historyView() {
    Column() {
      Row() {
        Text(L10n.translate('搜索历史'))
          .fontSize(13)
          .fontColor(this.theme.textSecondary)
        Blank()
        Pressable({
          onTap: () => {
            this.clearHistory()
          },
          haptic: true
        }) {
          Text('清空')
            .fontSize(12)
            .fontColor(this.theme.brandColor)
            .padding(4)
        }
      }
      .width('100%')
      .margin({ bottom: 8 })

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.history, (h: string) => {
          Pressable({
            onTap: () => {
              this.query = h
              this.runSearch()
            },
            haptic: true
          }) {
            Text(h)
              .fontSize(12)
              .fontColor(this.theme.textPrimary)
              .backgroundColor(this.theme.chipBg)
              .borderRadius(RADIUS_CHIP)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .margin({ right: 6, bottom: 6 })
              .maxLines(1)
              .constraintSize({ maxWidth: 200 })
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }, (h: string) => h)
      }
      .width('100%')

      if (this.history.length === 0) {
        Text('输入关键词，一次搜遍短片、演员、工作室、标签和合集')
          .fontSize(12)
          .fontColor(this.theme.textSecondary)
          .width('100%')
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('全局搜索'),
        subtitle: '短片 / 演员 / 工作室 / 标签 / 合集',
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(15)
          .fontColor([this.theme.textSecondary])
          .margin({ right: 6 })
        TextInput({ text: this.query, placeholder: L10n.translate('搜索全部') })
          .layoutWeight(1)
          .fontSize(14)
          .height(36)
          .backgroundColor(Color.Transparent)
          .placeholderColor(this.theme.textSecondary)
          .fontColor(this.theme.textPrimary)
          .onChange((v: string) => {
            this.onChange(v)
          })
          .onSubmit(() => {
            if (this.timer >= 0) {
              clearTimeout(this.timer)
              this.timer = -1
            }
            this.runSearch()
          })
        if (this.query.length > 0) {
          Pressable({
            onTap: () => {
              this.query = ''
              this.clearResults()
            },
            haptic: true
          }) {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(14)
              .fontColor([this.theme.textSecondary])
              .padding(6)
          }
        }
      }
      .width('100%')
      .height(42)
      .padding({ left: GAP_M, right: GAP_M })
      .backgroundColor(this.theme.cardBg)
      .borderRadius(RADIUS_CHIP)
      .border({ width: 1, color: this.theme.cardBorder })
      .margin({ left: PAD_PAGE, right: PAD_PAGE, top: 6, bottom: 6 })

      if (this.loading) {
        Row() {
          LoadingProgress().width(20).height(20)
          Text(L10n.translate('搜索中…')).fontSize(12).fontColor(this.theme.textSecondary).margin({ left: 6 })
        }
        .width('100%')
        .padding({ top: 10, bottom: 10 })
        .justifyContent(FlexAlign.Center)
      }
      if (this.errorText.length > 0) {
        Text(this.errorText)
          .fontSize(12)
          .fontColor('#FFE84026')
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 8, bottom: 8 })
      }

      Scroll() {
        Column() {
          if (this.query.trim().length === 0) {
            this.historyView()
          } else if (this.searched && this.totalCount() === 0 && !this.loading && this.errorText.length === 0) {
            Text(L10n.translate('没有找到相关内容'))
              .fontSize(14)
              .fontColor(this.theme.textSecondary)
              .width('100%')
              .textAlign(TextAlign.Center)
              .margin({ top: 40 })
          } else {
            if (this.scenes.length > 0) {
              this.sectionHeader('短片', this.scenes.length, 'pages/SceneListPage')
              ForEach(this.scenes, (s: Scene) => {
                this.imageRow(s.id, this.sceneTitle(s), this.sceneSub(s), s.poster, 'pages/SceneDetailPage')
              }, (s: Scene) => s.id)
            }
            if (this.performers.length > 0) {
              this.sectionHeader('演员', this.performers.length, 'pages/PerformerListPage')
              ForEach(this.performers, (p: Performer) => {
                this.imageRow(p.id, p.name, (p.scene_count > 0 ? p.scene_count.toString() + ' 部' : '演员'),
                  p.image_path, 'pages/PerformerDetailPage')
              }, (p: Performer) => p.id)
            }
            if (this.studios.length > 0) {
              this.sectionHeader('工作室', this.studios.length, 'pages/StudioListPage')
              ForEach(this.studios, (s: Studio) => {
                this.imageRow(s.id, s.name, (s.scene_count > 0 ? s.scene_count.toString() + ' 部' : '工作室'),
                  s.image_path, 'pages/StudioDetailPage')
              }, (s: Studio) => s.id)
            }
            if (this.tags.length > 0) {
              this.sectionHeader('标签', this.tags.length, 'pages/TagsPage')
              ForEach(this.tags, (t: Tag) => {
                this.textRow(t.id, t.name, (t.scene_count > 0 ? t.scene_count.toString() + ' 部' : '标签'),
                  'pages/TagDetailPage')
              }, (t: Tag) => t.id)
            }
            if (this.groups.length > 0) {
              this.sectionHeader('合集', this.groups.length, 'pages/GroupsPage')
              ForEach(this.groups, (g: GroupDto) => {
                this.textRow(this.groupId(g), this.groupName(g), this.groupSub(g), 'pages/GroupDetailPage')
              }, (g: GroupDto) => this.groupId(g))
            }
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 4, bottom: 30 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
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
