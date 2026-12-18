/**
 * StashSift — 任务队列
 *
 * 展示 Stash 的 jobQueue：状态、描述、子任务进度，3 秒自动刷新。
 */
import { hilog } from '@kit.PerformanceAnalysisKit'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { JobDto } from '../models/Models'
import { GlassCard } from '../components/GlassCard'
import { BatchQueue, BatchJob } from '../common/BatchQueue'
import { GlassNavBar } from '../components/GlassNavBar'
import { RefreshBar } from '../components/RefreshBar'
import { GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop } from '../common/GlassUtils'
import { RADIUS_CARD, RADIUS_CHIP, PAD_PAGE, GAP_M, GAP_S } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { TaskStatus } from '../common/TaskStatus'
import { TextTemplate } from '../common/TextTemplate'
import { CacheRegistry } from '../common/CacheRegistry'
import {
  pollBackoffMs,
  shouldShowError,
  resolveTasksViewState,
  TasksViewState
} from '../common/TasksState'

/** 任务队列缓存：进页面先显示上次的任务列表，再后台刷新 / 轮询 */
class StashTasksCache {
  static jobs: JobDto[] = []
  static stamp: number = 0
  /** 是否曾成功加载过（用于区分「成功加载但为空」与「尚未加载成功」） */
  static loaded: boolean = false

  static put(list: JobDto[]): void {
    StashTasksCache.jobs = list.slice()
    StashTasksCache.stamp = Date.now()
    StashTasksCache.loaded = true
  }

  static clear(): void {
    StashTasksCache.jobs = []
    StashTasksCache.stamp = 0
    StashTasksCache.loaded = false
  }
}

CacheRegistry.register((): void => {
  StashTasksCache.clear()
})

@Entry
@Component
struct StashTasksPage {
  @State jobs: JobDto[] = []
  /** 首屏且没有旧数据时才整页加载 */
  @State loading: boolean = true
  /** 后台静默刷新中（导航栏下方细进度条；轮询时不显示） */
  @State refreshing: boolean = false
  @State errorText: string = ''
  private timerId: number = -1
  /** 轮询是否开启（页面可见）；关闭后加载结束也不再排下一次 */
  private polling: boolean = false
  /** 连续失败次数：达到 FAIL_THRESHOLD 才设置 errorText */
  private failStreak: number = 0
  /** 是否成功加载过至少一次：只有成功加载且队列为空才显示「空闲」 */
  @State loadedOnce: boolean = false
  /** 下一次轮询的间隔（毫秒），按连续失败次数取轮询退避阶梯 */
  private pollMs: number = pollBackoffMs(0)
  /** 同一时刻只允许一个加载在飞，避免轮询与首屏刷新并发重复请求 */
  private inFlight: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  aboutToAppear(): void {
    // 先把上次成功拉到的任务灌进来秒开，再后台静默刷新
    if (StashTasksCache.jobs.length > 0) {
      this.jobs = StashTasksCache.jobs.slice()
    }
    this.loadedOnce = StashTasksCache.loaded || this.jobs.length > 0
    this.loading = this.jobs.length === 0 && !this.loadedOnce
    // 首次进入就显示本地批量任务卡（BatchQueue 是进程内单例，可能在其他页刚提交过）
    this.localJobs = BatchQueue.instance.list().slice()
    // 进入页面算一次手动刷新，显示细进度条；3 秒轮询不显示
    this.load(true)
    this.startTimer()
  }

  aboutToDisappear(): void {
    this.stopTimer()
  }

  /** 开启轮询：页面可见时按当前间隔刷新，每次加载结束后再排下一次 */
  private startTimer(): void {
    this.polling = true
    this.scheduleNext()
  }

  /** 排下一次轮询（先清掉已有定时器，保证同一时刻只有一个） */
  private scheduleNext(): void {
    if (!this.polling) {
      return
    }
    if (this.timerId >= 0) {
      clearTimeout(this.timerId)
    }
    this.timerId = setTimeout(() => {
      this.timerId = -1
      this.load(false)
    }, this.pollMs)
  }

  /** 页面被覆盖 / 销毁时停掉轮询，避免后台一直请求 */
  private stopTimer(): void {
    this.polling = false
    if (this.timerId >= 0) {
      clearTimeout(this.timerId)
      this.timerId = -1
    }
  }

  /** 两次任务列表是否完全一致（id + 状态 + 子任务）；null 入参按空列表处理 */
  private sameJobs(a: JobDto[], b: JobDto[]): boolean {
    const la: JobDto[] = a === undefined || a === null ? [] : a
    const lb: JobDto[] = b === undefined || b === null ? [] : b
    if (la.length !== lb.length) {
      return false
    }
    for (let i = 0; i < la.length; i++) {
      const x: JobDto = la[i]
      const y: JobDto = lb[i]
      if ((x.id === undefined ? '' : x.id) !== (y.id === undefined ? '' : y.id)) {
        return false
      }
      if ((x.status === undefined ? '' : x.status) !== (y.status === undefined ? '' : y.status)) {
        return false
      }
      const sx: string[] = x.subTasks === undefined || x.subTasks === null ? [] : x.subTasks
      const sy: string[] = y.subTasks === undefined || y.subTasks === null ? [] : y.subTasks
      if (sx.length !== sy.length) {
        return false
      }
      for (let k = 0; k < sx.length; k++) {
        if (sx[k] !== sy[k]) {
          return false
        }
      }
    }
    return true
  }
  /** 按任务号升序：先提交的排上面（进行中的自然在最顶）；null 入参按空列表处理 */
  private sortJobs(list: JobDto[]): JobDto[] {
    if (list === undefined || list === null) {
      return []
    }
    try {
      const out: JobDto[] = list.slice()
      out.sort((a: JobDto, b: JobDto) => {
        const sa: string = a.id === undefined ? '0' : a.id
        const sb: string = b.id === undefined ? '0' : b.id
        const na: number = parseInt(sa, 10)
        const nb: number = parseInt(sb, 10)
        const va: number = isNaN(na) ? 0 : na
        const vb: number = isNaN(nb) ? 0 : nb
        return va - vb
      })
      return out
    } catch (e) {
      hilog.warn(0x0000, 'StashSift-Tasks', 'sort failed, keep original order')
      return list
    }
  }
  private async load(showBar: boolean = false): Promise<void> {
    if (this.inFlight) {
      // 上一轮还在飞：本次轮询跳过，但要把下一次排上，否则轮询会断
      this.scheduleNext()
      return
    }
    this.inFlight = true
    const hadData: boolean = this.jobs.length > 0
    if (hadData && showBar) {
      this.refreshing = true
    }
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      // jobQueue() 已保证返回非 null；这里再兜一层，防御未来回归
      const raw: JobDto[] | null = await api.jobQueue() as JobDto[] | null
      const next: JobDto[] = this.sortJobs(raw === undefined || raw === null ? [] : raw)
      // 数据没变就不刷新，避免每 3 秒整表重绘（看起来像一直转圈）
      if (!this.sameJobs(this.jobs, next)) {
        this.jobs = next
        StashTasksCache.put(next)
      } else {
        StashTasksCache.loaded = true
      }
      // 成功：清零连续失败，标记已成功加载，轮询恢复 3 秒
      this.failStreak = 0
      this.pollMs = pollBackoffMs(0)
      this.errorText = ''
      this.loadedOnce = true
    } catch (e) {
      const msg: string = (e as Error).message
      this.failStreak = this.failStreak + 1
      // 连续失败达到阈值才提示，单次抖动只记日志
      if (shouldShowError(this.failStreak)) {
        this.errorText = TextTemplate.fill(L10n.translate('加载失败：{0}'), [msg])
      }
      // 指数退避：3s→6s→12s→30s 封顶
      this.pollMs = pollBackoffMs(this.failStreak)
      hilog.error(0x0000, 'StashSift-Tasks', 'load failed (%{public}d): %{public}s', this.failStreak, msg)
    } finally {
      this.loading = false
      this.refreshing = false
      this.inFlight = false
      // 本次加载结束后排下一次轮询（间隔取上面的退避结果）
      this.scheduleNext()
    }
  }

  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0
  @StorageProp('batchVersion') @Watch('onBatchChanged') batchVersion: number = 0
  @State localJobs: BatchJob[] = []

  onThemeChanged(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
  }

  onPageShow(): void {
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
    // 从别的页返回：恢复轮询
    this.startTimer()
  }

  onPageHide(): void {
    // 被别的页覆盖：暂停轮询
    this.stopTimer()
  }

  private statusColor(s: string): string {
    if (s === 'FINISHED') {
      return '#FF3FA45B'
    }
    if (s === 'RUNNING') {
      return '#FF0A59F7'
    }
    if (s === 'FAILED' || s === 'CANCELLED' || s === 'STOPPING') {
      return '#FFE84026'
    }
    return '#FF999999'
  }

  /**
   * 状态标签：已知状态走 L10n（「已完成 / 进行中 / 失败 / 已取消 / 停止中 / 排队中」），
   * 未知状态按服务端原文显示（不把服务端字符串丢进翻译表，避免误译）。
   */
  private statusLabel(s: string): string {
    const src: string = TaskStatus.labelSource(s)
    return src.length > 0 ? L10n.translate(src) : s
  }

  /** 任务标题：取描述首段；描述为空时用本地化的「任务」 */
  private jobTitle(j: JobDto): string {
    const d: string = j.description === undefined ? '' : j.description
    if (d.length === 0) {
      return L10n.translate('任务')
    }
    const cut: number = d.indexOf('\n')
    return cut > 0 ? d.substring(0, cut) : d
  }

  /** 任务详情：描述剩余部分 */
  private jobDetail(j: JobDto): string {
    const d: string = j.description === undefined ? '' : j.description
    const cut: number = d.indexOf('\n')
    return cut > 0 ? d.substring(cut + 1).trim() : ''
  }

  @Builder
  jobCard(j: JobDto) {
    Column() {
      GlassCard({ style: GlassStyle.REGULAR, theme: this.theme }) {
        Column() {
          // 标题行
          Row() {
            Text(this.jobTitle(j))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.theme.textPrimary)
              .layoutWeight(1)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.statusLabel(j.status === undefined ? '' : j.status))
              .fontSize(11)
              .fontColor(Color.White)
              .backgroundColor(this.statusColor(j.status === undefined ? '' : j.status))
              .borderRadius(RADIUS_CHIP)
              .padding({ left: 9, right: 9, top: 3, bottom: 3 })
              .margin({ left: GAP_S })
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          // 详情（路径等）
          if (this.jobDetail(j).length > 0) {
            Text(this.jobDetail(j))
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .width('100%')
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .margin({ top: 6 })
          }

          // 子任务
          if (j.subTasks !== undefined && j.subTasks.length > 0) {
            Column() {
              ForEach(j.subTasks, (sub: string, i: number) => {
                Row() {
                  Text('·')
                    .fontSize(11)
                    .fontColor(this.theme.textSecondary)
                    .width(10)
                  Text(sub)
                    .fontSize(11)
                    .fontColor(this.theme.textSecondary)
                    .layoutWeight(1)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .width('100%')
                .alignItems(VerticalAlign.Top)
                .margin({ top: 4 })
              }, (sub: string, i: number) => sub + i.toString())
            }
            .width('100%')
            .padding({ top: GAP_S, left: 2 })
          }

          // 进行中动画条
          if (j.status === 'RUNNING') {
            Row() {
              LoadingProgress().width(14).height(14)
              Text(L10n.translate('正在处理…'))
                .fontSize(11)
                .fontColor(this.theme.brandColor)
                .margin({ left: 6 })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
            .margin({ top: GAP_S })
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .margin({ bottom: GAP_M - 4 })
  }

  @Builder
  localJobCard(j: BatchJob) {
    GlassCard({ style: GlassStyle.ULTRA_THIN, title: j.title, theme: this.theme }) {
      Column() {
        Row() {
          Text(j.running ? L10n.translate('进行中') : L10n.translate('已结束'))
            .fontSize(11)
            .fontColor(j.running ? this.theme.brandColor : this.theme.textSecondary)
          Blank()
          Text(j.done.toString() + '/' + j.total.toString() +
            (j.failed > 0 ? (' · ' + TextTemplate.fill(L10n.translate('失败 {0}'), [j.failed.toString()])) : ''))
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
        }
        .width('100%')
        Progress({ value: j.done + j.failed, total: j.total, type: ProgressType.Linear })
          .width('100%')
          .height(4)
          .color(this.theme.brandColor)
          .margin({ top: 6 })
        if (j.message.length > 0) {
          Text(j.message)
            .fontSize(10)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .margin({ top: 4 })
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  onBatchChanged(): void {
    this.localJobs = BatchQueue.instance.list().slice()
  }

  /** 当前页面应展示的状态：区分「尚未加载成功」与「成功加载但为空」 */
  private viewState(): TasksViewState {
    return resolveTasksViewState(this.loading, this.loadedOnce, this.jobs.length, this.errorText)
  }

  /** 导航栏副标题：未成功加载前不能显示「空闲」 */
  private subtitleText(): string {
    if (this.jobs.length > 0) {
      return TextTemplate.fill(L10n.translate('共 {0} 个任务'), [this.jobs.length.toString()])
    }
    const vs: TasksViewState = this.viewState()
    if (vs === TasksViewState.IDLE) {
      return L10n.translate('空闲')
    }
    if (vs === TasksViewState.ERROR) {
      return L10n.translate('加载失败')
    }
    if (vs === TasksViewState.RETRYING) {
      return L10n.translate('正在重试…')
    }
    return L10n.translate('加载中…')
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('任务队列'),
        subtitle: this.subtitleText(),
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      // 后台静默刷新：只有进入页面 / 手动刷新才显示细进度条，3 秒轮询不闪
      RefreshBar({ visible: this.refreshing, color: this.theme.brandColor })

      // 本地批量任务（标签 / 演员 / 工作室 / 集合 / 合并）
      if (this.localJobs.length > 0) {
        Scroll() {
          Column() {
            ForEach(this.localJobs, (j: BatchJob) => {
              this.localJobCard(j)
            }, (j: BatchJob) => j.id)
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE, top: GAP_S })
        }
        .constraintSize({ maxHeight: 200 })
        .width('100%')
        .scrollBar(BarState.Off)
      }

      if (this.viewState() === TasksViewState.LOADING) {
        Column() {
          LoadingProgress().width(28).height(28)
        }
        .layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
      } else if (this.viewState() === TasksViewState.LIST) {
        Scroll() {
          Column() {
            // 有旧任务时轮询 / 刷新失败：列表照常显示，只在顶部提示一句
            if (this.errorText.length > 0) {
              Text(this.errorText)
                .fontSize(11)
                .fontColor('#FFE84026')
                .width('100%')
                .margin({ bottom: GAP_S })
            }
            ForEach(this.jobs, (j: JobDto, idx: number) => {
              this.jobCard(j)
            }, (j: JobDto, idx: number) => (j.id === undefined ? idx.toString() : j.id))
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE, top: GAP_M, bottom: 32 })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
      } else if (this.viewState() === TasksViewState.ERROR) {
        Column() {
          Text(this.errorText).fontSize(13).fontColor('#FFE84026')
          Text(L10n.translate('下拉或稍后重试')).fontSize(11).fontColor(this.theme.textSecondary).margin({ top: 6 })
        }
        .layoutWeight(1).width('100%')
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else if (this.viewState() === TasksViewState.RETRYING) {
        Column() {
          LoadingProgress().width(24).height(24)
          Text(L10n.translate('正在重试…'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.textPrimary)
            .margin({ top: GAP_M })
          Text(L10n.translate('还没有成功加载任务队列，网络恢复后会自动刷新'))
            .fontSize(11)
            .fontColor(this.theme.textSecondary)
            .margin({ top: GAP_S })
        }
        .layoutWeight(1).width('100%')
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            SymbolGlyph($r('sys.symbol.checkmark_circle'))
              .fontSize(40)
              .fontColor([this.theme.textSecondary])
            Text(L10n.translate('空闲'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.theme.textPrimary)
              .margin({ top: GAP_M })
            Text(L10n.translate('当前没有排队中的任务'))
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .margin({ top: GAP_S })
            Text(L10n.translate('扫描 / 生成 / 清理任务会实时显示在这里'))
              .fontSize(11)
              .fontColor(this.theme.textSecondary)
              .margin({ top: GAP_S })
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE, top: GAP_M })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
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
}