/**
 * StashSift — 去重 / 合并（基于 phash 距离）
 *
 * 扫描结果按组展示：组内点封面选「保留哪一条」，其余条目显示与它的
 * 时长 / 大小 / 分辨率差异；时长差用 files 里的数据在本地过滤，
 * 拖动阈值即时生效（不重新请求服务端）。
 */
import { router } from '@kit.ArkUI'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Scene, SceneDto } from '../models/Models'
import { AuthImage } from '../components/AuthImage'
import { GlassNavBar } from '../components/GlassNavBar'
import {
  GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop, HMS_ERROR
} from '../common/GlassUtils'
import { RADIUS_CARD, RADIUS_CHIP, RADIUS_S, PAD_PAGE, GAP_M, GAP_S } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { Pressable } from '../components/Pressable'

/** 一组重复短片：keepId 是用户选中的「保留」条目 */
class DupGroup {
  key: string = ''
  scenes: Scene[] = []
  keepId: string = ''

  constructor(key: string, scenes: Scene[], keepId: string) {
    this.key = key
    this.scenes = scenes
    this.keepId = keepId
  }
}

@Entry
@Component
struct DedupePage {
  @State groups: DupGroup[] = []
  /** 指纹距离：0 = 完全一致，越大越宽松 */
  @State distance: number = 0
  /** 时长差上限（秒），0 = 不限 */
  @State maxDurDiff: number = 0
  @State scanned: boolean = false
  @State busy: boolean = false
  @State message: string = ''
  /** 非空表示删除确认浮层打开（值是组 key） */
  @State confirmKey: string = ''
  /** 确认浮层里「同时删除磁盘文件」，默认关闭 */
  @State deleteFiles: boolean = false
  /** 删文件时必须手输的确认词 */
  @State typedConfirm: string = ''
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  private async scan(): Promise<void> {
    this.busy = true
    this.message = '正在扫描…'
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const raw: SceneDto[][] = await api.findDuplicateScenes(this.distance)
      const out: DupGroup[] = []
      for (let i = 0; i < raw.length; i++) {
        const scenes: Scene[] = Scene.listFromDto(raw[i])
        if (scenes.length < 2) {
          continue
        }
        out.push(new DupGroup(scenes[0].id, scenes, scenes[0].id))
      }
      this.groups = out
      this.scanned = true
      this.message = out.length === 0
        ? '没有找到重复项（调大指纹距离再试）'
        : ('找到 ' + out.length.toString() + ' 组重复')
    } catch (e) {
      this.message = '扫描失败：' + (e as Error).message
    }
    this.busy = false
  }

  /** 组内时长跨度（秒）；没有可用的时长数据时返回 0，避免误过滤 */
  private groupSpread(g: DupGroup): number {
    let min: number = -1
    let max: number = -1
    for (let i = 0; i < g.scenes.length; i++) {
      const d: number = g.scenes[i].duration
      if (d <= 0) {
        continue
      }
      if (min < 0 || d < min) {
        min = d
      }
      if (max < 0 || d > max) {
        max = d
      }
    }
    if (min < 0) {
      return 0
    }
    return max - min
  }

  /** 本地时长差过滤：只隐藏跨度超阈值的组，不重新请求服务端 */
  private visibleGroups(): DupGroup[] {
    if (this.maxDurDiff <= 0) {
      return this.groups
    }
    const out: DupGroup[] = []
    for (let i = 0; i < this.groups.length; i++) {
      if (this.groupSpread(this.groups[i]) <= this.maxDurDiff) {
        out.push(this.groups[i])
      }
    }
    return out
  }

  private hiddenCount(): number {
    return this.groups.length - this.visibleGroups().length
  }

  private groupOfKey(key: string): DupGroup | null {
    for (let i = 0; i < this.groups.length; i++) {
      if (this.groups[i].key === key) {
        return this.groups[i]
      }
    }
    return null
  }

  private keepOf(g: DupGroup): Scene | null {
    for (let i = 0; i < g.scenes.length; i++) {
      if (g.scenes[i].id === g.keepId) {
        return g.scenes[i]
      }
    }
    return null
  }

  /** 改组内保留项；重建数组，保证 ForEach（key 含 keepId）能刷新 */
  private selectKeep(g: DupGroup, id: string): void {
    const out: DupGroup[] = []
    for (let i = 0; i < this.groups.length; i++) {
      const cur: DupGroup = this.groups[i]
      if (cur.key === g.key) {
        out.push(new DupGroup(cur.key, cur.scenes, id))
      } else {
        out.push(cur)
      }
    }
    this.groups = out
  }

  private titleOf(s: Scene): string {
    return s.title.length === 0 ? '（无标题）' : s.title
  }

  private durText(sec: number): string {
    if (sec <= 0) {
      return '—'
    }
    const total: number = Math.round(sec)
    const h: number = Math.floor(total / 3600)
    const m: number = Math.floor((total % 3600) / 60)
    const s: number = total % 60
    const ss: string = s < 10 ? '0' + s.toString() : s.toString()
    if (h > 0) {
      const mm: string = m < 10 ? '0' + m.toString() : m.toString()
      return h.toString() + ':' + mm + ':' + ss
    }
    return m.toString() + ':' + ss
  }

  private sizeText(bytes: number): string {
    if (bytes <= 0) {
      return '—'
    }
    const gb: number = bytes / (1024 * 1024 * 1024)
    if (gb >= 1) {
      return gb.toFixed(2) + ' GB'
    }
    const mb: number = bytes / (1024 * 1024)
    if (mb >= 1) {
      return mb.toFixed(1) + ' MB'
    }
    return (bytes / 1024).toFixed(0) + ' KB'
  }

  /** 短片所有文件的体积合计（多文件短片不只看首个文件） */
  private filesSizeOf(s: Scene): number {
    let total: number = 0
    for (let i = 0; i < s.files.length; i++) {
      total = total + s.files[i].size
    }
    return total
  }

  private resText(s: Scene): string {
    if (s.files.length === 0) {
      return '—'
    }
    const w: number = s.files[0].width
    const h: number = s.files[0].height
    if (w <= 0 || h <= 0) {
      return '—'
    }
    return w.toString() + '×' + h.toString()
  }

  /** 与「保留」条目相比的差异摘要 */
  private diffText(keep: Scene, s: Scene): string {
    const parts: string[] = []
    if (keep.duration > 0 && s.duration > 0) {
      const d: number = s.duration - keep.duration
      parts.push(d === 0 ? '时长相同'
        : ('时长 ' + (d > 0 ? '+' : '-') + this.durText(Math.abs(d))))
    }
    const keepSize: number = this.filesSizeOf(keep)
    const dsz: number = this.filesSizeOf(s) - keepSize
    if (keepSize > 0 && dsz !== 0) {
      parts.push('大小 ' + (dsz > 0 ? '+' : '-') + this.sizeText(Math.abs(dsz)))
    }
    const keepRes: string = this.resText(keep)
    const res: string = this.resText(s)
    if (keepRes !== '—' && res !== '—' && keepRes !== res) {
      parts.push('分辨率不同')
    }
    return parts.length === 0 ? '与所选一致' : parts.join(' · ')
  }

  /** 与组内当前保留项比较（保留项可能还没选中） */
  private diffOf(g: DupGroup, s: Scene): string {
    if (s.id === g.keepId) {
      return '当前保留'
    }
    const keep: Scene | null = this.keepOf(g)
    if (keep === null) {
      return '与所选一致'
    }
    return this.diffText(keep, s)
  }

  private keepTitleOf(g: DupGroup): string {
    const keep: Scene | null = this.keepOf(g)
    return keep === null ? '—' : this.titleOf(keep)
  }

  private openConfirm(g: DupGroup): void {
    this.confirmKey = g.key
    this.deleteFiles = false
    this.typedConfirm = ''
  }

  private closeConfirm(): void {
    this.confirmKey = ''
    this.deleteFiles = false
    this.typedConfirm = ''
  }

  private canDelete(): boolean {
    if (!this.deleteFiles) {
      return true
    }
    return this.typedConfirm.trim() === '删除文件'
  }

  /** 删除组内除保留项以外的所有条目 */
  private async doDelete(): Promise<void> {
    const g: DupGroup | null = this.groupOfKey(this.confirmKey)
    if (g === null) {
      return
    }
    const ids: string[] = []
    for (let i = 0; i < g.scenes.length; i++) {
      if (g.scenes[i].id !== g.keepId) {
        ids.push(g.scenes[i].id)
      }
    }
    if (ids.length === 0) {
      this.closeConfirm()
      return
    }
    const withFile: boolean = this.deleteFiles
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const ok: boolean = await api.destroyScenes(ids, withFile)
      if (!ok) {
        this.message = '删除失败：服务端没有返回结果'
        this.busy = false
        return
      }
      this.closeConfirm()
      await this.scan()
      this.message = '已删除 ' + ids.length.toString() + ' 条重复项' +
        (withFile ? '（含磁盘文件）' : '（文件保留）')
    } catch (e) {
      this.message = '删除失败：' + (e as Error).message
    }
    this.busy = false
  }

  /** 其余条目合并到选中的保留项 */
  private async mergeIntoKept(g: DupGroup): Promise<void> {
    const ids: string[] = []
    for (let i = 0; i < g.scenes.length; i++) {
      if (g.scenes[i].id !== g.keepId) {
        ids.push(g.scenes[i].id)
      }
    }
    if (ids.length === 0) {
      return
    }
    this.busy = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const ok: boolean = await api.mergeScenes(ids, g.keepId, true, true)
      if (!ok) {
        this.message = '合并失败：服务端没有返回结果'
        this.busy = false
        return
      }
      await this.scan()
      this.message = '已合并 ' + ids.length.toString() + ' 条到所选保留项'
    } catch (e) {
      this.message = '合并失败：' + (e as Error).message
    }
    this.busy = false
  }

  @Builder
  sliderCard() {
    Column() {
      Row() {
        Text('指纹距离').fontSize(13).fontColor(this.theme.textPrimary)
        Blank()
        Text(this.distance === 0 ? '完全一致' : this.distance.toString())
          .fontSize(12).fontColor(this.theme.brandColor)
      }
      .width('100%')

      Slider({
        value: this.distance,
        min: 0,
        max: 20,
        step: 1,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .trackThickness(4)
        .selectedColor(this.theme.brandColor)
        .trackColor(this.theme.chipBg)
        .blockColor(this.theme.brandColor)
        .onChange((v: number) => {
          this.distance = Math.round(v)
        })

      Text('0 = 完全一致；调大后会多出相似但不完全相同的条目')
        .fontSize(10).fontColor(this.theme.textSecondary)
        .width('100%').margin({ bottom: GAP_M })

      Row() {
        Text('时长差').fontSize(13).fontColor(this.theme.textPrimary)
        Blank()
        Text(this.maxDurDiff <= 0 ? '不限' : ('≤ ' + this.maxDurDiff.toString() + ' 秒'))
          .fontSize(12).fontColor(this.theme.brandColor)
      }
      .width('100%')

      Slider({
        value: this.maxDurDiff,
        min: 0,
        max: 300,
        step: 5,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .trackThickness(4)
        .selectedColor(this.theme.brandColor)
        .trackColor(this.theme.chipBg)
        .blockColor(this.theme.brandColor)
        .onChange((v: number) => {
          this.maxDurDiff = Math.round(v)
        })

      Text('0 = 不限；组内时长跨度超过阈值就整组隐藏（本地过滤，拖动即时生效）')
        .fontSize(10).fontColor(this.theme.textSecondary)
        .width('100%')

      Row() {
        Pressable({
          onTap: () => {
            if (!this.busy) {
              this.scan()
            }
          },
          haptic: true
        }) {
          Text(this.busy ? '处理中…' : '开始扫描')
            .fontSize(12).fontColor(this.busy ? this.theme.textSecondary : Color.White)
            .backgroundColor(this.busy ? this.theme.chipBg : this.theme.brandColor)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 14, right: 14, top: 7, bottom: 7 })
        }
      }
      .width('100%').justifyContent(FlexAlign.End).margin({ top: GAP_M })
    }
    .width('100%').padding(GAP_M)
    .backgroundColor(this.theme.cardBg).borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .backgroundEffect({ radius: 20, saturation: 1.35 })
    .margin({ left: PAD_PAGE, right: PAD_PAGE, bottom: GAP_S })
  }

  @Builder
  dupItem(g: DupGroup, s: Scene) {
    Pressable({
      onTap: () => {
        this.selectKeep(g, s.id)
      },
      haptic: true,
      longPressEnabled: true,
      onLongPress: () => {
        router.pushUrl({ url: 'pages/SceneDetailPage', params: { 'id': s.id } })
      }
    }) {
      Column() {
        Stack({ alignContent: Alignment.TopEnd }) {
          Column() {
            AuthImage({ rawPath: s.poster })
          }
          .width('100%').aspectRatio(16 / 9).clip(true)

          if (g.keepId === s.id) {
            Text('保留')
              .fontSize(10).fontColor(Color.White)
              .backgroundColor(this.theme.brandColor)
              .borderRadius(RADIUS_CHIP)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .margin({ top: 4, right: 4 })
          }
        }
        .width('100%')
        .borderRadius(RADIUS_S)
        .border({
          width: g.keepId === s.id ? 2 : 1,
          color: g.keepId === s.id ? this.theme.brandColor : this.theme.cardBorder
        })
        .clip(true)

        Text(this.titleOf(s))
          .fontSize(11).fontColor(this.theme.textPrimary)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%').margin({ top: 4 })

        Text(this.durText(s.duration) + ' · ' + this.sizeText(this.filesSizeOf(s)))
          .fontSize(10).fontColor(this.theme.textSecondary)
          .width('100%').maxLines(1).margin({ top: 2 })

        Text(this.resText(s))
          .fontSize(10).fontColor(this.theme.textSecondary)
          .width('100%').maxLines(1)

        Text(this.diffOf(g, s))
          .fontSize(10)
          .fontColor(g.keepId === s.id ? this.theme.textSecondary : this.theme.brandColor)
          .width('100%').maxLines(2).margin({ top: 2 })
      }
      .width(156)
      .margin({ right: GAP_S })
    }
  }

  @Builder
  groupCard(g: DupGroup, idx: number) {
    Column() {
      Row() {
        Text('第 ' + (idx + 1).toString() + ' 组')
          .fontSize(13).fontWeight(FontWeight.Bold).fontColor(this.theme.textPrimary)
        Blank()
        Text(g.scenes.length.toString() + ' 条')
          .fontSize(11).fontColor(this.theme.textSecondary)
      }
      .width('100%').margin({ bottom: GAP_S })

      Scroll() {
        Row() {
          ForEach(g.scenes, (s: Scene) => {
            this.dupItem(g, s)
          }, (s: Scene) => s.id)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      Row() {
        Text('保留：' + this.keepTitleOf(g))
          .fontSize(11).fontColor(this.theme.textSecondary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1).margin({ right: GAP_S })

        Pressable({
          onTap: () => {
            if (!this.busy) {
              this.mergeIntoKept(g)
            }
          },
          haptic: true
        }) {
          Text('合并到所选')
            .fontSize(12).fontColor(Color.White)
            .backgroundColor(this.theme.brandColor)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .margin({ right: GAP_S })
        }
        Pressable({
          onTap: () => {
            if (!this.busy) {
              this.openConfirm(g)
            }
          },
          haptic: true
        }) {
          Text('删除其余')
            .fontSize(12).fontColor(HMS_ERROR)
            .backgroundColor(this.theme.chipBg)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        }
      }
      .width('100%').margin({ top: GAP_M })
    }
    .width('100%').padding(GAP_M)
    .backgroundColor(this.theme.cardBg).borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .backgroundEffect({ radius: 20, saturation: 1.35 }).margin({ bottom: GAP_S })
  }

  @Builder
  confirmPanel() {
    Column() {
      Text('删除重复项')
        .fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.theme.textPrimary)
        .width('100%')

      Text(this.confirmKey.length === 0 ? '' : this.confirmSummary())
        .fontSize(12).fontColor(this.theme.textSecondary)
        .width('100%').margin({ top: GAP_S })

      Row() {
        Column() {
          Text('同时删除磁盘文件').fontSize(13).fontColor(this.theme.textPrimary)
          Text('默认只删库内记录，文件留在磁盘上')
            .fontSize(10).fontColor(this.theme.textSecondary).margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.deleteFiles })
          .selectedColor(HMS_ERROR)
          .onChange((on: boolean) => {
            this.deleteFiles = on
            this.typedConfirm = ''
          })
      }
      .width('100%').margin({ top: GAP_M })

      if (this.deleteFiles) {
        Text('文件将被永久删除，无法恢复。请输入「删除文件」确认：')
          .fontSize(11).fontColor(HMS_ERROR)
          .width('100%').margin({ top: GAP_S })

        TextInput({ text: this.typedConfirm, placeholder: '删除文件' })
          .fontSize(14).height(40).width('100%')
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

      Row() {
        Button('取消')
          .layoutWeight(1).height(40).fontSize(14)
          .backgroundColor(this.theme.chipBg)
          .fontColor(this.theme.textPrimary)
          .borderRadius(RADIUS_CHIP)
          .enabled(!this.busy)
          .onClick(() => {
            this.closeConfirm()
          })
        Blank().width(GAP_S)
        Button(this.deleteFiles ? '删除（含文件）' : '删除')
          .layoutWeight(1).height(40).fontSize(14)
          .backgroundColor(HMS_ERROR)
          .fontColor(Color.White)
          .borderRadius(RADIUS_CHIP)
          .enabled(!this.busy && this.canDelete())
          .opacity(this.canDelete() ? 1 : 0.4)
          .onClick(() => {
            if (this.canDelete() && !this.busy) {
              this.doDelete()
            }
          })
      }
      .width('100%').margin({ top: GAP_M })
    }
    .width('86%').padding(20)
    .backgroundColor(this.theme.surfaceBg)
    .borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .shadow({ radius: 30, color: this.theme.cardShadow })
  }

  /** 确认浮层的摘要文案（组可能已被重新扫描替换，取不到就退回空串） */
  private confirmSummary(): string {
    const g: DupGroup | null = this.groupOfKey(this.confirmKey)
    if (g === null) {
      return ''
    }
    const keep: Scene | null = this.keepOf(g)
    const keepTitle: string = keep === null ? '—' : this.titleOf(keep)
    return '保留《' + keepTitle + '》，删除其余 ' + (g.scenes.length - 1).toString() + ' 条'
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        // 语言切换广播：读取 langVersion 让本页在切语言时重建
        Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
        GlassNavBar({
          title: L10n.translate('去重'),
          subtitle: this.message,
          theme: this.theme, style: GlassStyle.REGULAR
        })

        this.sliderCard()

        if (this.groups.length > 0) {
          Text('共 ' + this.groups.length.toString() + ' 组 · 显示 ' +
            this.visibleGroups().length.toString() + ' 组' +
            (this.hiddenCount() > 0 ? ('（时长差隐藏 ' + this.hiddenCount().toString() + ' 组）') : '') +
            '　点封面选保留，长按看详情')
            .fontSize(11).fontColor(this.theme.textSecondary)
            .width('100%').padding({ left: PAD_PAGE, right: PAD_PAGE, bottom: GAP_S })
        }

        if (this.visibleGroups().length === 0) {
          Column() {
            Text(this.busy ? '正在扫描…'
              : (this.scanned
                ? (this.groups.length > 0 ? '当前时长差下没有可显示的组，调大阈值试试' : '没有找到重复项')
                : '调好距离后点「开始扫描」'))
              .fontSize(13).fontColor(this.theme.textSecondary)
          }
          .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
        } else {
          List({ space: 0 }) {
            ForEach(this.visibleGroups(), (g: DupGroup, idx: number) => {
              ListItem() {
                this.groupCard(g, idx)
              }
            }, (g: DupGroup) => g.key + '|' + g.keepId)
          }
          .layoutWeight(1).width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE, bottom: 24 })
          .scrollBar(BarState.Off)
        }
      }
      .width('100%').height('100%')

      if (this.confirmKey.length > 0) {
        Column() {
          this.confirmPanel()
        }
        .width('100%').height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#66000000')
        .onClick(() => {
          // 吞掉浮层背景上的点击，避免误触到下层列表
        })
      }
    }
    .width('100%').height('100%')
    .linearGradient({ angle: 160, colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]] })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
