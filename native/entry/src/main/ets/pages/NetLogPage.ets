/**
 * StashSift — 网络日志
 */
import { NetLog, NetLogEntry } from '../api/StashApi'
import { GlassCard } from '../components/GlassCard'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassStyle, GlassTheme, GLASS_THEME_LIGHT, GlassBackdrop, currentGlassTheme, currentBackdrop, buildMaterial } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import { TextTemplate } from '../common/TextTemplate'
import { RADIUS_CHIP } from '../common/Responsive'

@Entry
@Component
struct NetLogPage {
  @State entries: NetLogEntry[] = []
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  aboutToAppear(): void {
    this.entries = NetLog.instance.list()
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0

  /** 系统深浅色变化时即时跟随 */
  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }
  /** 返回本页时刷新主题（设置页切换外观后立即生效） */
  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }
  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('网络日志'),
        subtitle: TextTemplate.fill(L10n.translate('共 {0} 条'), [this.entries.length.toString()]),
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      if (this.entries.length === 0) {
        Column() {
          Text(L10n.translate('暂无日志')).fontSize(16).fontColor(this.theme.textSecondary)
          Text(L10n.translate('发起请求后这里会记录每一条 GraphQL 调用'))
            .fontSize(12).fontColor(this.theme.textSecondary).margin({ top: 8 })
        }
        .layoutWeight(1).width('100%')
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            ForEach(this.entries, (e: NetLogEntry, idx: number) => {
              Column() {
                GlassCard({ style: GlassStyle.ULTRA_THIN, theme: this.theme }) {
                  Column() {
                    Row() {
                      Text(e.title)
                        .fontSize(12)
                        .fontColor(e.level === 'ERROR' ? '#FFE84026' : this.theme.textPrimary)
                        .layoutWeight(1)
                        .maxLines(1)
                      Text(e.status.toString() + ' · ' + e.ms.toString() + 'ms')
                        .fontSize(10)
                        .fontColor(this.theme.textSecondary)
                    }
                    .width('100%')

                    // 区分传输错误（网络 / 超时，status 0）与 HTTP 错误；可重试的再单独标出来
                    Row() {
                      Text(e.status === 0 ? L10n.translate('传输错误') : TextTemplate.fill(L10n.translate('HTTP {0}'), [e.status.toString()]))
                        .fontSize(9)
                        .fontColor(e.ok ? '#FF64BB5C' : '#FFE84026')
                        .backgroundColor(this.theme.chipBg)
                        .borderRadius(RADIUS_CHIP)
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      if (!e.ok && e.retryable) {
                        Text(L10n.translate('可重试'))
                          .fontSize(9)
                          .fontColor('#FFB020')
                          .backgroundColor(this.theme.chipBg)
                          .borderRadius(RADIUS_CHIP)
                          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                          .margin({ left: 4 })
                      }
                    }
                    .width('100%')
                    .margin({ top: 3 })

                    if (e.message.length > 0) {
                      Text(e.message)
                        .fontSize(10)
                        .fontColor(this.theme.textSecondary)
                        .width('100%')
                        .maxLines(2)
                        .margin({ top: 3 })
                    }
                  }
                  .width('100%')
                }
              }
              .width('100%')
              .margin({ bottom: 6 })
            }, (e: NetLogEntry, idx: number) => idx.toString())
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 24 })
        }
        .layoutWeight(1).width('100%')
      }
    }
    .width('100%').height('100%')
    .linearGradient({
      angle: 160,
      colors: [[this.bd.top, 0.0], [this.bd.mid, 0.5], [this.bd.bottom, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
