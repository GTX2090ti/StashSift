/**
 * StashSift — 设置页（ArkTS 原生）
 */
import { router, window, promptAction } from '@kit.ArkUI'
import { common, bundleManager } from '@kit.AbilityKit'
import { AppSettings, Appearance } from '../settings/AppSettings'
import { Profile } from '../models/Models'
import { StashApi, FavoriteTagStatus } from '../api/StashApi'
import { NetSwitch } from '../common/NetSwitch'
import { GlassCard } from '../components/GlassCard'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassStyle, GlassTheme, GLASS_THEME_LIGHT, GlassBackdrop, currentGlassTheme, currentBackdrop, buildMaterial, syncSystemBar } from '../common/GlassUtils'
import { L10n, AppLanguage } from '../settings/L10n'
import { openInBrowser } from '../common/Browser'
import { tapFeedback } from '../common/Haptics'
import { Pressable } from '../components/Pressable'

@Entry
@Component
struct SettingsPage {
  @State appearance: string = 'system'
  @State language: string = 'system'
  @State safeMode: boolean = false
  @State bioLock: boolean = false
  @State autoSwitch: boolean = true
  @State profileNames: string[] = []
  @State profileDescs: string[] = []
  @State scanning: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @State versionName: string = ''
  @State versionCode: number = 0
  @State favTagExists: boolean = false
  @State favTagText: string = '检测中…'
  @State favTagChecking: boolean = false
  private readonly githubUrl: string = 'https://github.com/GTX2090ti/StashSift'

  aboutToAppear(): void {
    bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION)
      .then((info: bundleManager.BundleInfo) => {
        this.versionName = info.versionName
        this.versionCode = info.versionCode
      })
      .catch((e: Error) => {
        console.error('[SettingsPage] getBundleInfoForSelf failed: ' + e.message)
      })
    this.appearance = AppSettings.instance.appearance
    this.language = AppSettings.instance.language
    this.safeMode = AppSettings.instance.safeMode
    this.bioLock = AppSettings.instance.biometricLock
    const names: string[] = []
    const descs: string[] = []
    for (let i = 0; i < AppSettings.instance.profiles.length; i++) {
      const p: Profile = AppSettings.instance.profiles[i]
      names.push(p.name)
      const parts: string[] = []
      if (p.lanUrl.length > 0) {
        parts.push(p.lanUrl)
      }
      if (p.wanUrl.length > 0) {
        parts.push(p.wanUrl)
      }
      descs.push(parts.join('  ·  '))
    }
    this.profileNames = names
    this.profileDescs = descs
    this.loadFavoriteTag()
  }

  /** 查询收藏标签是否存在（只读，不新建） */
  private async loadFavoriteTag(): Promise<void> {
    this.favTagChecking = true
    this.favTagText = '检测中…'
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const st: FavoriteTagStatus = await api.favoriteTagStatus()
      this.favTagExists = st.exists
      this.favTagText = st.exists ? '已就绪' : '未创建'
    } catch (e) {
      this.favTagExists = false
      this.favTagText = '检测失败'
    }
    this.favTagChecking = false
  }

  /** 一键初始化：不存在就创建 FAVORITE 标签（幂等） */
  private async initFavoriteTag(): Promise<void> {
    if (this.favTagChecking) {
      return
    }
    this.favTagChecking = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      await api.ensureFavoriteTag()
      this.favTagExists = true
      this.favTagText = '已就绪'
      promptAction.showToast({
        message: api.favoriteTagWasCreated() ? '已创建收藏标签「FAVORITE」' : '收藏标签已存在',
        duration: 2500
      })
    } catch (e) {
      promptAction.showToast({ message: '创建失败：' + (e as Error).message, duration: 3000 })
      this.favTagText = '未创建'
    }
    this.favTagChecking = false
  }

  private async setAppearance(a: Appearance): Promise<void> {
    AppSettings.instance.appearance = a
    this.appearance = a
    await AppSettings.instance.flush()
    // 立即刷新主题与背景（无需重启）
    this.theme = currentGlassTheme()
    this.bd = currentBackdrop()
    this.syncSystemBar()
  }

  /** 同步状态栏/导航栏图标颜色 */
  private syncSystemBar(): void {
    try {
      const ctx = getContext(this) as common.UIAbilityContext
      syncSystemBar(ctx, this.theme.isDark)
    } catch (e) {
      console.error('[SettingsPage] syncSystemBar failed')
    }
  }

  @Builder
  appearanceChip(a: Appearance, label: string) {
    Pressable({
      onTap: () => {
        this.setAppearance(a)
      },
      haptic: true
    }) {
      Text(label)
        .fontSize(14)
        .fontColor(this.appearance === a ? Color.White : this.theme.textSecondary)
        .backgroundColor(this.appearance === a ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(8)
        .padding({ left: 14, right: 14, top: 8, bottom: 8 })
    }
  }

  private async setLanguage(code: string): Promise<void> {
    this.language = code
    AppSettings.instance.language = code
    L10n.apply(L10n.fromCode(code))
    await AppSettings.instance.flush()
  }

  @Builder
  languageChip(code: string, label: string) {
    Pressable({
      onTap: () => {
        this.setLanguage(code)
      },
      haptic: true
    }) {
      Text(label)
        .fontSize(13)
        .fontColor(this.language === code ? Color.White : this.theme.textSecondary)
        .backgroundColor(this.language === code ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(8)
        .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    }
  }

  /** 触发扫描（先确认） */
  private doScan(rescan: boolean): void {
    AlertDialog.show({
      title: rescan ? '全量重扫' : '扫描媒体库',
      message: rescan
        ? '重新读取所有文件并重建元数据，耗时较长。确定继续？'
        : '只扫描新增或变更的文件，速度较快。确定继续？',
      primaryButton: { value: '取消', action: () => { } },
      secondaryButton: {
        value: '开始',
        action: () => {
          this.runScan(rescan)
        }
      }
    })
  }

  private async runScan(rescan: boolean): Promise<void> {
    this.scanning = true
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      const ok: boolean = await api.scanLibrary(rescan)
      const msg: string = ok ? '扫描已提交，可在「任务队列」查看进度' : '扫描提交失败'
      promptAction.showToast({ message: msg, duration: 2200 })
    } catch (e) {
      promptAction.showToast({ message: '扫描失败：' + (e as Error).message, duration: 2500 })
    }
    this.scanning = false
  }

  /** 动作型条目（点击执行，不跳页） */
  @Builder
  actionRow(icon: Resource, title: string, desc: string, divider: boolean, onTap: () => void) {
    Column() {
      Pressable({ onTap: onTap, haptic: true }) {
        Row() {
          SymbolGlyph(icon).fontSize(22).fontColor([this.theme.brandColor]).margin({ right: 12 })
          Column() {
            Text(title).fontSize(14).fontColor(this.theme.textPrimary)
            Text(desc).fontSize(12).fontColor(this.theme.textSecondary).margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          if (this.scanning) {
            LoadingProgress().width(18).height(18)
          } else {
            SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(10).fontColor([this.theme.textSecondary])
          }
        }
        .width('100%')
        .height(60)
        .padding({ left: 14, right: 14 })
      }

      if (divider) {
        Divider().color(this.theme.divider).margin({ left: 48 })
      }
    }
  }

  private async openGithub(): Promise<void> {
    const ctx = getContext(this) as common.UIAbilityContext
    const ok: boolean = await openInBrowser(ctx, this.githubUrl)
    if (!ok) {
      promptAction.showToast({ message: '打开 GitHub 失败，请检查浏览器是否可用' })
    }
  }

  /** 功能条目（官方符号图标 + 标题 + 说明 + 箭头） */
  @Builder
  funcRow(icon: Resource, title: string, desc: string, route: string, divider: boolean) {
    Column() {
      Pressable({
        onTap: () => {
          router.pushUrl({ url: route })
        },
        haptic: true
      }) {
        Row() {
          SymbolGlyph(icon)
            .fontSize(22)
            .fontColor([this.theme.brandColor])
            .margin({ right: 12 })
          Column() {
            Text(title)
              .fontSize(14)
              .fontColor(this.theme.textPrimary)
            Text(desc)
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(10)
            .fontColor([this.theme.textSecondary])
        }
        .width('100%')
        .height(60)
        .padding({ left: 14, right: 14 })
      }

      if (divider) {
        Divider()
          .color(this.theme.divider)
          .margin({ left: 48 })
      }
    }
    .width('100%')
  }
  @StorageProp('themeVersion') @Watch('onThemeChanged') themeVersion: number = 0
  @StorageProp('langVersion') langVersion: number = 0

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
        title: L10n.translate('设置'),
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      Scroll() {
        Column() {
          Column() {
            GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('外观'), theme: this.theme }) {
              Row() {
                this.appearanceChip(Appearance.LIGHT, L10n.translate('浅色'))
                Blank().width(8)
                this.appearanceChip(Appearance.DARK, L10n.translate('深色'))
                Blank().width(8)
                this.appearanceChip(Appearance.SYSTEM, L10n.translate('跟随系统'))
              }
              .width('100%')
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          Column() {
            GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('语言'), theme: this.theme }) {
              Flex({ wrap: FlexWrap.Wrap }) {
                this.languageChip('system', L10n.translate('跟随系统'))
                Blank().width(8)
                this.languageChip('zh', L10n.translate('中文'))
                Blank().width(8)
                this.languageChip('en', 'English')
                Blank().width(8)
                this.languageChip('ja', L10n.translate('日本語'))
              }
              .width('100%')
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          Column() {
            GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
              Row() {
                Text(L10n.translate('安全模式'))
                  .fontSize(14)
                  .fontColor(this.theme.textPrimary)
                Blank()
                Toggle({ type: ToggleType.Switch, isOn: this.safeMode })
                  .onChange((isOn: boolean) => {
                    this.safeMode = isOn
                    AppSettings.instance.safeMode = isOn
                    AppStorage.setOrCreate('safeMode', isOn)
                    AppSettings.instance.flush()
                  })
              }
              .width('100%')
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          Column() {
            GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
              Row() {
                Text(L10n.translate('生物识别锁'))
                  .fontSize(14)
                  .fontColor(this.theme.textPrimary)
                Blank()
                Toggle({ type: ToggleType.Switch, isOn: this.bioLock })
                  .onChange((isOn: boolean) => {
                    this.bioLock = isOn
                    AppSettings.instance.biometricLock = isOn
                    AppSettings.instance.flush()
                  })
              }
              .width('100%')
            }
          }
          .width('100%')
          .margin({ bottom: 12 })
          // 内外网自动切换
          Column() {
            GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
              Column() {
                Row() {
                  Text(L10n.translate('自动切换内外网'))
                    .fontSize(14)
                    .fontColor(this.theme.textPrimary)
                  Blank()
                  Toggle({ type: ToggleType.Switch, isOn: this.autoSwitch })
                    .onChange((isOn: boolean) => {
                      this.autoSwitch = isOn
                      if (isOn) {
                        NetSwitch.autoPick(true)
                      }
                    })
                }
                .width('100%')
                Text(this.autoSwitch
                  ? (L10n.translate('当前生效地址') + '：' + (AppSettings.instance.isLan() ? L10n.translate('内网') : L10n.translate('外网')))
                  : L10n.translate('已关闭自动切换，使用上次选择的地址'))
                  .fontSize(11)
                  .fontColor(this.theme.textSecondary)
                  .width('100%')
                  .margin({ top: 4 })
                Text(L10n.translate('内网') + ' ' + (AppSettings.instance.lanUrl.length > 0 ? AppSettings.instance.lanUrl : L10n.translate('未配置')))
                  .fontSize(10)
                  .fontColor(this.theme.textSecondary)
                  .width('100%')
                  .maxLines(1)
                  .margin({ top: 2 })
                Text(L10n.translate('外网') + ' ' + (AppSettings.instance.wanUrl.length > 0 ? AppSettings.instance.wanUrl : L10n.translate('未配置')))
                  .fontSize(10)
                  .fontColor(this.theme.textSecondary)
                  .width('100%')
                  .maxLines(1)
                  .margin({ top: 2 })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
          .margin({ bottom: 12 })


          // 收藏标签：短片收藏依赖 FAVORITE 标签，缺失时这里可以一键初始化
          Column() {
            GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
              Column() {
                Row() {
                  Column() {
                    Text(L10n.translate('收藏标签'))
                      .fontSize(14)
                      .fontColor(this.theme.textPrimary)
                    Text('收藏 = FAVORITE 标签 + favorite_at；新库首次收藏会自动创建')
                      .fontSize(10)
                      .fontColor(this.theme.textSecondary)
                      .margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text(this.favTagChecking ? '检测中…' : this.favTagText)
                    .fontSize(12)
                    .fontColor(this.favTagExists ? this.theme.brandColor : this.theme.textSecondary)
                }
                .width('100%')

                Button(this.favTagExists ? L10n.translate('重新检测') : L10n.translate('一键初始化'))
                  .height(34)
                  .fontSize(12)
                  .width('100%')
                  .backgroundColor(this.favTagExists ? this.theme.chipBg : this.theme.brandColor)
                  .fontColor(this.favTagExists ? this.theme.textPrimary : Color.White)
                  .borderRadius(8)
                  .margin({ top: 10 })
                  .enabled(!this.favTagChecking)
                  .onClick(() => {
                    tapFeedback()
                    if (this.favTagExists) {
                      this.loadFavoriteTag()
                    } else {
                      this.initFavoriteTag()
                    }
                  })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          if (this.profileNames.length > 0) {
            Column() {
              GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('已有档案'), theme: this.theme }) {
                Column() {
                  ForEach(this.profileNames, (name: string, idx: number) => {
                    Row() {
                      Column() {
                        Text(name)
                          .fontSize(14)
                          .fontColor(this.theme.textPrimary)
                        Text(this.profileDescs[idx])
                          .fontSize(12)
                          .fontColor(this.theme.textSecondary)
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)
                    }
                    .width('100%')
                    .padding({ top: 6, bottom: 6 })
                  }, (name: string) => name)
                }
                .width('100%')
              }
            }
            .width('100%')
            .margin({ bottom: 12 })
          }

          Row() {
            Button(L10n.translate('服务器设置'))
              .layoutWeight(1)
              .height(44)
              .backgroundColor(this.theme.brandColor)
              .fontColor(Color.White)
              .borderRadius(8)
              .onClick(() => {
                tapFeedback()
                router.pushUrl({ url: 'pages/ServerSettingsPage' })
              })
            Blank().width(10)
            Button(L10n.translate('切换服务器档案'))
              .layoutWeight(1)
              .height(44)
              .backgroundColor(this.theme.chipBg)
              .fontColor(this.theme.textPrimary)
              .borderRadius(8)
              .onClick(() => {
                tapFeedback()
                router.replaceUrl({ url: 'pages/LoginPage' })
              })
          }
          .width('100%')

          // 功能入口
          Text(L10n.translate('功能'))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.theme.textPrimary)
            .width('100%').margin({ top: 20, bottom: 10 })

          Column() {
            this.funcRow($r('sys.symbol.clock'), L10n.translate('任务队列'), L10n.translate('扫描 / 生成 / 清理任务进度'),
              'pages/StashTasksPage', true)
            this.funcRow($r('sys.symbol.arrow_clockwise'), L10n.translate('扫描'), L10n.translate('增量 / 全量 / 指定文件夹扫描'),
              'pages/ScanPage', true)
            this.funcRow($r('sys.symbol.histogram'), L10n.translate('媒体库统计'), L10n.translate('查看数量 / 大小 / 时长汇总'),
              'pages/StatsPage', true)
            this.funcRow($r('sys.symbol.magnifyingglass'), L10n.translate('刮削'), L10n.translate('刮削 / Fantia 刮削'),
              'pages/ScrapeHubPage', true)
            this.funcRow($r('sys.symbol.checkmark_circle'), L10n.translate('批量识别'), L10n.translate('按来源顺序自动匹配短片元数据'),
              'pages/IdentifyPage', true)
            this.funcRow($r('sys.symbol.arrow_clockwise'), L10n.translate('刮削器安装'), L10n.translate('从索引源安装 / 卸载刮削器包'),
              'pages/ScraperStorePage', true)
            this.funcRow($r('sys.symbol.gearshape'), L10n.translate('插件'), L10n.translate('管理 Stash 插件与插件任务'),
              'pages/PluginsPage', true)
            this.funcRow($r('sys.symbol.doc_text'), L10n.translate('数据导出'), L10n.translate('导出服务端对象并保存到手机'),
              'pages/DataExportPage', true)
            this.funcRow($r('sys.symbol.doc_text'), L10n.translate('网络日志'), L10n.translate('查看 GraphQL 请求记录'),
              'pages/NetLogPage', true)
            this.funcRow($r('sys.symbol.info_circle'), L10n.translate('网络诊断'), L10n.translate('连接 / 延迟 / 请求统计'),
              'pages/DiagnosticsPage', true)
            this.funcRow($r('sys.symbol.info_circle'), L10n.translate('版本发布'), L10n.translate('查看 GitHub 更新日志与下载链接'),
              'pages/ReleasesPage', false)
          }
          .width('100%')
          .backgroundColor(this.theme.cardBg)
          .borderRadius(16)
          .border({ width: 1, color: this.theme.cardBorder })
          .backgroundEffect({ radius: 20, saturation: 1.35 })

          Text(L10n.translate('关于'))
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.theme.textPrimary)
            .width('100%').margin({ top: 20, bottom: 10 })

          GlassCard({ style: GlassStyle.THIN, theme: this.theme }) {
            Column() {
              Row() {
                SymbolGlyph($r('sys.symbol.info_circle'))
                  .fontSize(22).fontColor([this.theme.brandColor]).margin({ right: 12 })
                Column() {
                  Text('StashSift').fontSize(14).fontColor(this.theme.textPrimary)
                  Text('Stash 媒体库的鸿蒙原生客户端')
                    .fontSize(12).fontColor(this.theme.textSecondary).margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start).layoutWeight(1)
                Text(this.versionName.length > 0
                  ? 'v' + this.versionName + ' (' + this.versionCode.toString() + ')' : '读取中…')
                  .fontSize(12).fontColor(this.theme.textSecondary)
              }
              .width('100%').height(60)
              Divider().color(this.theme.divider).margin({ left: 34 })
              Pressable({
                onTap: () => {
                  this.openGithub()
                },
                haptic: true
              }) {
                Row() {
                  SymbolGlyph($r('sys.symbol.link'))
                    .fontSize(22).fontColor([this.theme.brandColor]).margin({ right: 12 })
                  Column() {
                    Text('GitHub').fontSize(14).fontColor(this.theme.textPrimary)
                    Text('查看项目与下载更新')
                      .fontSize(12).fontColor(this.theme.textSecondary).margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start).layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize(10).fontColor([this.theme.textSecondary])
                }
                .width('100%').height(60)
              }
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 24 })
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
  }
}
