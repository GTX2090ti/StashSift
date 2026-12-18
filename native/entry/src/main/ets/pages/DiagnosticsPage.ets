/**
 * StashSift — 网络诊断（与 NetLogPage 的原始请求日志分开）
 *
 * - 当前连接档案与内外网地址
 * - 一键复测：对 version() 连续探测 3 次，给出每次耗时与最小/平均/最大
 * - 请求统计：复用 NetLog 的内存请求记录，按 operation 聚合
 */
import { promptAction } from '@kit.ArkUI'
import { AppSettings } from '../settings/AppSettings'
import { StashApi, NetLog, NetLogEntry, OperationStat, ApiException } from '../api/StashApi'
import { GlassCard } from '../components/GlassCard'
import { GlassNavBar } from '../components/GlassNavBar'
import {
  GlassStyle, GlassTheme, GlassBackdrop,
  currentGlassTheme, currentBackdrop
} from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import { TextTemplate } from '../common/TextTemplate'
import { Pressable } from '../components/Pressable'
import { tapFeedback } from '../common/Haptics'
import { GAP_S, GAP_M, RADIUS_CHIP } from '../common/Responsive'

class ProbeResult {
  ok: boolean = false
  ms: number = 0
  version: string = ''
  error: string = ''
  /** 失败类型：传输错误（网络 / 超时）/ HTTP 错误；成功时为空串 */
  kind: string = ''
  /** 该次失败是否属于可重试的传输类错误（取 ApiException.retryable） */
  retryable: boolean = false

  constructor(ok: boolean, ms: number, version: string, error: string) {
    this.ok = ok
    this.ms = ms
    this.version = version
    this.error = error
  }
}

@Entry
@Component
struct DiagnosticsPage {
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @State busy: boolean = false
  @State probes: ProbeResult[] = []
  @State version: string = ''
  @State stats: OperationStat[] = []
  @State totalRequests: number = 0
  @State failedRequests: number = 0
  @State lastRun: string = ''

  aboutToAppear(): void {
    this.refreshStats()
    this.runProbe()
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0
  @StorageProp('langVersion') langVersion: number = 0

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  private refreshStats(): void {
    this.stats = NetLog.instance.stats()
    let total: number = 0
    let failed: number = 0
    for (let i = 0; i < this.stats.length; i++) {
      total = total + this.stats[i].count
      failed = failed + (this.stats[i].count - this.stats[i].okCount)
    }
    this.totalRequests = total
    this.failedRequests = failed
  }

  private async runProbe(): Promise<void> {
    if (this.busy) {
      return
    }
    this.busy = true
    this.probes = []
    this.version = ''
    const list: ProbeResult[] = []
    const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
    for (let i = 0; i < 3; i++) {
      const started: number = Date.now()
      try {
        const v: string = await api.version()
        const ms: number = Date.now() - started
        if (v.length === 0) {
          list.push(new ProbeResult(false, ms, '', '服务端没有返回版本'))
        } else {
          list.push(new ProbeResult(true, ms, v, ''))
          this.version = v
        }
      } catch (e) {
        const r: ProbeResult = new ProbeResult(false, Date.now() - started, '', (e as Error).message)
        // 用 ApiException 的 statusCode / retryable 区分传输错误与 HTTP 错误
        if (e instanceof ApiException) {
          const apiErr: ApiException = e as ApiException
          r.retryable = apiErr.retryable
          r.kind = apiErr.statusCode === 0
            ? L10n.translate('传输错误')
            : TextTemplate.fill(L10n.translate('HTTP {0}'), [apiErr.statusCode.toString()])
        }
        list.push(r)
      }
      this.probes = list.slice()
    }
    const now: Date = new Date()
    const pad = (n: number): string => n < 10 ? '0' + n.toString() : n.toString()
    this.lastRun = pad(now.getHours()) + ':' + pad(now.getMinutes()) + ':' + pad(now.getSeconds())
    this.refreshStats()
    this.busy = false
  }

  private okProbes(): ProbeResult[] {
    const out: ProbeResult[] = []
    for (let i = 0; i < this.probes.length; i++) {
      if (this.probes[i].ok) {
        out.push(this.probes[i])
      }
    }
    return out
  }

  private minMs(): number {
    const ok: ProbeResult[] = this.okProbes()
    if (ok.length === 0) {
      return 0
    }
    let v: number = ok[0].ms
    for (let i = 1; i < ok.length; i++) {
      if (ok[i].ms < v) {
        v = ok[i].ms
      }
    }
    return v
  }

  private maxMs(): number {
    const ok: ProbeResult[] = this.okProbes()
    let v: number = 0
    for (let i = 0; i < ok.length; i++) {
      if (ok[i].ms > v) {
        v = ok[i].ms
      }
    }
    return v
  }

  private avgMs(): number {
    const ok: ProbeResult[] = this.okProbes()
    if (ok.length === 0) {
      return 0
    }
    let sum: number = 0
    for (let i = 0; i < ok.length; i++) {
      sum = sum + ok[i].ms
    }
    return Math.round(sum / ok.length)
  }

  private successCount(): number {
    return this.okProbes().length
  }

  private activeSlotText(): string {
    return AppSettings.instance.isLan() ? L10n.translate('内网') : L10n.translate('外网')
  }

  private profileText(): string {
    const n: string = AppSettings.instance.profileName
    return n.length > 0 ? n : L10n.translate('未配置')
  }

  private urlText(v: string): string {
    return v.length > 0 ? v : L10n.translate('未配置')
  }

  @Builder
  infoRow(label: string, value: string, color: string) {
    Row() {
      Text(label)
        .fontSize(12)
        .fontColor(this.theme.textSecondary)
        .width(92)
      Text(value)
        .fontSize(12)
        .fontColor(color.length > 0 ? color : this.theme.textPrimary)
        .layoutWeight(1)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding({ top: 5, bottom: 5 })
  }

  /** 单次探测失败文案：kind + 可重试 + 冒号按语言模板拼接（英文半角、日文全角） */
  private probeErrorText(p: ProbeResult): string {
    if (p.kind.length === 0) {
      return p.error
    }
    const kind: string = p.retryable ? p.kind + ' · ' + L10n.translate('可重试') : p.kind
    return TextTemplate.fill(L10n.translate('{0}：{1}'), [kind, p.error])
  }

  @Builder
  statRow(s: OperationStat) {
    Column() {
      Row() {
        Text(s.op)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(TextTemplate.fill(L10n.translate('{0} 次'), [s.count.toString()]))
          .fontSize(11)
          .fontColor(this.theme.textSecondary)
      }
      .width('100%')

      Row() {
        Text(TextTemplate.fill(L10n.translate('成功率 {0}%'), [s.successRate().toFixed(1)]))
          .fontSize(10)
          .fontColor(s.okCount === s.count ? '#FF64BB5C' : '#FFE84026')
        Text(TextTemplate.fill(L10n.translate('平均/最大 {0} / {1} ms'),
          [s.avgMs().toString(), s.maxMs.toString()]))
          .fontSize(10)
          .fontColor(this.theme.textSecondary)
          .margin({ left: 12 })
      }
      .width('100%')
      .margin({ top: 2 })

      if (s.lastFailure.length > 0) {
        Text(TextTemplate.fill(L10n.translate('最近失败：{0}'), [s.lastFailure]))
          .fontSize(10)
          .fontColor('#FFE84026')
          .width('100%')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 2 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: this.theme.cardBorder })
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('网络诊断'),
        subtitle: this.version.length > 0 ? ('Stash ' + this.version) : L10n.translate('未检测'),
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      Scroll() {
        Column() {
          // 当前连接
          Column() {
            GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('当前档案'), theme: this.theme }) {
              Column() {
                this.infoRow(L10n.translate('档案名'), this.profileText(), '')
                this.infoRow(L10n.translate('内网地址'), this.urlText(AppSettings.instance.lanUrl), '')
                this.infoRow(L10n.translate('外网地址'), this.urlText(AppSettings.instance.wanUrl), '')
                this.infoRow(L10n.translate('生效地址'), this.activeSlotText(), this.theme.brandColor)
                this.infoRow('URL', this.urlText(AppSettings.instance.baseUrl), '')
              }
              .width('100%')
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 一键复测
          Column() {
            GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('地址探测'), theme: this.theme }) {
            Column() {
              Row() {
                Column() {
                  Text(this.busy ? L10n.translate('探测中…') : L10n.translate('一键复测'))
                    .fontSize(14)
                    .fontColor(this.theme.textPrimary)
                  Text(this.lastRun.length > 0
                    ? (L10n.translate('成功') + ' ' + this.successCount().toString() + ' / 3 · ' + this.lastRun)
                    : L10n.translate('未检测'))
                    .fontSize(10)
                    .fontColor(this.theme.textSecondary)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Button(this.busy ? '…' : L10n.translate('一键复测'))
                  .height(34)
                  .fontSize(12)
                  .fontColor(Color.White)
                  .backgroundColor(this.busy ? this.theme.textSecondary : this.theme.brandColor)
                  .borderRadius(RADIUS_CHIP)
                  .enabled(!this.busy)
                  .onClick(() => {
                    tapFeedback()
                    this.runProbe()
                  })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              if (this.probes.length > 0) {
                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(this.probes, (p: ProbeResult, i: number) => {
                    Text('#' + (i + 1).toString() + ' ' + (p.ok ? (p.ms.toString() + ' ms') : L10n.translate('失败')))
                      .fontSize(11)
                      .fontColor(p.ok ? '#FF64BB5C' : '#FFE84026')
                      .backgroundColor(this.theme.chipBg)
                      .borderRadius(RADIUS_CHIP)
                      .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                      .margin({ right: 6, top: 8 })
                  }, (p: ProbeResult, i: number) => i.toString() + p.ms.toString())
                }
                .width('100%')

                if (this.successCount() > 0) {
                  Row() {
                    Text(L10n.translate('最小') + ' ' + this.minMs().toString() + ' ms')
                      .fontSize(11).fontColor(this.theme.textSecondary)
                    Text(L10n.translate('平均') + ' ' + this.avgMs().toString() + ' ms')
                      .fontSize(11).fontColor(this.theme.textSecondary).margin({ left: 12 })
                    Text(L10n.translate('最大') + ' ' + this.maxMs().toString() + ' ms')
                      .fontSize(11).fontColor(this.theme.textSecondary).margin({ left: 12 })
                  }
                  .width('100%')
                  .margin({ top: 8 })
                }

                ForEach(this.probes, (p: ProbeResult, i: number) => {
                  if (!p.ok && p.error.length > 0) {
                    Text('#' + (i + 1).toString() + ' ' + this.probeErrorText(p))
                      .fontSize(10)
                      .fontColor('#FFE84026')
                      .width('100%')
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .margin({ top: 4 })
                  }
                }, (p: ProbeResult, i: number) => 'e' + i.toString())
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 请求统计
          Column() {
            GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('请求统计'), theme: this.theme }) {
            Column() {
              Row() {
                Text(TextTemplate.fill(L10n.translate('共 {0} 次 · 失败 {1}'),
                  [this.totalRequests.toString(), this.failedRequests.toString()]))
                  .fontSize(11)
                  .fontColor(this.theme.textSecondary)
                  .layoutWeight(1)
                Pressable({
                  onTap: () => {
                    NetLog.instance.clear()
                    this.refreshStats()
                    promptAction.showToast({ message: L10n.translate('已清除'), duration: 1500 })
                  },
                  haptic: true
                }) {
                  Text(L10n.translate('清除'))
                    .fontSize(11)
                    .fontColor(this.theme.brandColor)
                    .backgroundColor(this.theme.chipBg)
                    .borderRadius(RADIUS_CHIP)
                    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                }
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              if (this.stats.length === 0) {
                Column() {
                  Text(L10n.translate('暂无请求记录'))
                    .fontSize(12)
                    .fontColor(this.theme.textSecondary)
                  Text('发起任意 GraphQL 请求后，这里会按 operation 汇总')
                    .fontSize(10)
                    .fontColor(this.theme.textSecondary)
                    .margin({ top: 4 })
                }
                .width('100%')
                .alignItems(HorizontalAlign.Center)
                .padding({ top: 18, bottom: 18 })
              } else {
                ForEach(this.stats, (s: OperationStat) => {
                  this.statRow(s)
                }, (s: OperationStat) => s.op)
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
          .margin({ bottom: 24 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12 })
        .alignItems(HorizontalAlign.Start)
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