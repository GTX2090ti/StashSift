/**
 * StashSift — 数据导出
 *
 * 选择实体类型后调用服务端 exportObjects 生成导出包，
 * 下载到手机并让用户选择保存位置。导出所选入口在列表页多选栏。
 */
import { common } from '@kit.AbilityKit'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { Exporter, ExportSaveResult } from '../common/Exporter'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassCard } from '../components/GlassCard'
import { Pressable } from '../components/Pressable'
import {
  GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop
} from '../common/GlassUtils'
import { PAD_PAGE, RADIUS_CHIP } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { tapFeedback } from '../common/Haptics'

class ExportType {
  key: string = ''
  label: string = ''

  constructor(key: string, label: string) {
    this.key = key
    this.label = label
  }
}

@Entry
@Component
struct DataExportPage {
  @State selected: string[] = ['SCENE', 'PERFORMER', 'STUDIO', 'TAG', 'GROUP']
  @State includeDeps: boolean = true
  @State busy: boolean = false
  @State status: string = ''
  @State statusError: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0
  private types: ExportType[] = [
    new ExportType('SCENE', '短片'),
    new ExportType('PERFORMER', '演员'),
    new ExportType('STUDIO', '工作室'),
    new ExportType('TAG', '标签'),
    new ExportType('GROUP', '合集'),
    new ExportType('GALLERY', '图库'),
    new ExportType('IMAGE', '图片')
  ]

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  private isSelected(key: string): boolean {
    return this.selected.includes(key)
  }

  private toggle(key: string): void {
    const next: string[] = []
    let removed: boolean = false
    for (let i = 0; i < this.selected.length; i++) {
      if (this.selected[i] === key) {
        removed = true
      } else {
        next.push(this.selected[i])
      }
    }
    if (!removed) {
      next.push(key)
    }
    this.selected = next
  }

  @Builder
  chip(key: string, label: string) {
    Pressable({
      onTap: () => {
        this.toggle(key)
      },
      haptic: true
    }) {
      Text(label)
        .fontSize(13)
        .fontColor(this.isSelected(key) ? Color.White : this.theme.textPrimary)
        .backgroundColor(this.isSelected(key) ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .padding({ left: 14, right: 14, top: 7, bottom: 7 })
        .margin({ right: 8, bottom: 8 })
    }
  }

  private async doExport(): Promise<void> {
    if (this.selected.length === 0 || this.busy) {
      return
    }
    this.busy = true
    this.status = '正在生成导出包…'
    this.statusError = false
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const result: string = await api.exportObjects(this.selected, [], this.includeDeps)
      if (result.length === 0) {
        throw new Error('服务端没有返回导出文件')
      }
      this.status = '正在下载…'
      const url: string = Exporter.resolveUrl(AppSettings.instance.baseUrl, result)
      const ctx = getContext(this) as common.UIAbilityContext
      const name: string = 'stashsift-export-' + Date.now().toString() + '.zip'
      const saved: ExportSaveResult = await Exporter.downloadAndSave(ctx, url, name)
      if (saved.ok) {
        this.status = '已保存到：' + saved.path
        this.statusError = false
      } else {
        this.status = '保存失败：' + saved.message
        this.statusError = true
      }
    } catch (e) {
      this.status = '导出失败：' + (e as Error).message
      this.statusError = true
    }
    this.busy = false
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('数据导出'),
        subtitle: '服务端生成导出包，下载到手机保存',
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      Scroll() {
        Column() {
          Column() {
          GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('导出内容'), theme: this.theme }) {
            Column() {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.types, (t: ExportType) => {
                  this.chip(t.key, t.label)
                }, (t: ExportType) => t.key)
              }
              .width('100%')
              Row() {
                Column() {
                  Text(L10n.translate('包含关联对象'))
                    .fontSize(14)
                    .fontColor(this.theme.textPrimary)
                  Text('例如演员关联的标签、工作室等')
                    .fontSize(11)
                    .fontColor(this.theme.textSecondary)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.includeDeps })
                  .onChange((on: boolean) => {
                    this.includeDeps = on
                  })
              }
              .width('100%')
              .margin({ top: 6 })
            }
            .width('100%')
          }
          }
          .width('100%')
          .margin({ bottom: 12 })

          Button(this.busy ? L10n.translate('导出中…') : L10n.translate('开始导出'))
            .width('100%')
            .height(44)
            .fontSize(15)
            .backgroundColor(this.theme.brandColor)
            .fontColor(Color.White)
            .borderRadius(10)
            .enabled(!this.busy && this.selected.length > 0)
            .onClick(() => {
              tapFeedback()
              this.doExport()
            })

          if (this.status.length > 0) {
            Text(this.status)
              .fontSize(12)
              .fontColor(this.statusError ? '#FFE84026' : this.theme.textSecondary)
              .width('100%')
              .margin({ top: 12 })
              .textAlign(TextAlign.Center)
          }

          Text('说明：导出由 Stash 服务端生成（exportObjects），客户端只负责下载与保存。图库 / 图片相关导出需要服务端已启用对应内容。')
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .margin({ top: 16 })
        }
        .width('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 8, bottom: 30 })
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
