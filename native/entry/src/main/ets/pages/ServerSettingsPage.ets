/**
 * StashSift — 服务器设置（独立页）
 *
 * 修改当前档案的内网 / 外网地址、ApiKey，以及请求超时与 TLS 证书校验。
 * 保存后立即生效，不需要重新登录。
 */
import { promptAction, KeyboardAvoidMode } from '@kit.ArkUI'
import { AppSettings } from '../settings/AppSettings'
import { Profile } from '../models/Models'
import { StashApi } from '../api/StashApi'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassCard } from '../components/GlassCard'
import { GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop } from '../common/GlassUtils'
import { PAD_PAGE, GAP_M, GAP_S, RADIUS_CHIP } from '../common/Responsive'
import { tapFeedback } from '../common/Haptics'

@Entry
@Component
struct ServerSettingsPage {
  @State lanText: string = ''
  @State wanText: string = ''
  @State keyText: string = ''
  @State timeoutText: string = '15'
  @State verifyTls: boolean = true
  @State profileName: string = ''
  @State testing: boolean = false
  @State saving: boolean = false
  @State status: string = ''
  @State statusError: boolean = false
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  aboutToAppear(): void {
    try {
      this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE)
    } catch (e) {
      console.error('[ServerSettings] setKeyboardAvoidMode failed')
    }
    const p: Profile | null = AppSettings.instance.currentProfile
    if (p !== null) {
      this.profileName = p.name
      this.lanText = p.lanUrl
      this.wanText = p.wanUrl
      this.keyText = p.apiKey
    }
    this.timeoutText = AppSettings.instance.requestTimeoutSec.toString()
    this.verifyTls = AppSettings.instance.verifyTls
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

  private valid(): boolean {
    return this.lanText.trim().length > 0 || this.wanText.trim().length > 0
  }

  /** 超时限制在 5–600 秒，非法输入回退到 15 */
  private parsedTimeout(): number {
    const n: number = parseInt(this.timeoutText.trim(), 10)
    if (isNaN(n) || n <= 0) {
      return 15
    }
    if (n < 5) {
      return 5
    }
    if (n > 600) {
      return 600
    }
    return n
  }

  private baseForTest(): string {
    const lan: string = AppSettings.normalizeBase(this.lanText)
    if (lan.length > 0) {
      return lan
    }
    return AppSettings.normalizeBase(this.wanText)
  }

  private setStatus(msg: string, error: boolean): void {
    this.status = msg
    this.statusError = error
  }

  private async doTest(): Promise<void> {
    if (!this.valid()) {
      this.setStatus('请至少填写一个地址', true)
      return
    }
    this.testing = true
    this.setStatus('测试中…', false)
    try {
      // 用页面上尚未保存的值测试（超时 / TLS 临时覆盖，不写入设置）
      const api = new StashApi(this.baseForTest(), this.keyText.trim(),
        this.parsedTimeout(), this.verifyTls ? 1 : 0)
      const v: string = await api.version()
      this.setStatus('连接成功，Stash 版本 ' + v, false)
    } catch (e) {
      this.setStatus('连接失败：' + (e as Error).message, true)
    }
    this.testing = false
  }

  private async doSave(): Promise<void> {
    if (!this.valid()) {
      this.setStatus('请至少填写一个地址', true)
      return
    }
    this.saving = true
    try {
      AppSettings.instance.requestTimeoutSec = this.parsedTimeout()
      AppSettings.instance.verifyTls = this.verifyTls
      const ok: boolean = await AppSettings.instance.updateCurrentProfile(
        this.lanText, this.wanText, this.keyText)
      if (!ok) {
        // 极端情况：还没有任何档案，直接建一个
        await AppSettings.instance.upsertProfile(new Profile(
          'Stash',
          AppSettings.normalizeBase(this.lanText),
          AppSettings.normalizeBase(this.wanText),
          this.keyText.trim()))
        this.profileName = 'Stash'
      }
      this.setStatus('已保存，后续请求立即使用新配置', false)
      promptAction.showToast({ message: '服务器设置已保存', duration: 2000 })
    } catch (e) {
      this.setStatus('保存失败：' + (e as Error).message, true)
    }
    this.saving = false
  }

  @Builder
  fieldRow(label: string, hint: string, value: string, inputType: InputType,
    onChange: (v: string) => void) {
    Column() {
      Text(label)
        .fontSize(11).fontColor(this.theme.textSecondary)
        .width('100%').margin({ bottom: 4 })
      TextInput({ text: value, placeholder: hint })
        .type(inputType)
        .fontSize(14).fontColor(this.theme.textPrimary)
        .placeholderColor(this.theme.textSecondary)
        .backgroundColor(this.theme.chipBg).borderRadius(RADIUS_CHIP)
        .height(40).width('100%')
        .onChange((v: string) => onChange(v))
    }
    .width('100%').margin({ top: GAP_S })
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: '服务器设置',
        subtitle: this.profileName.length > 0 ? ('当前档案：' + this.profileName) : '尚未配置档案',
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      Scroll() {
        Column() {
          GlassCard({ style: GlassStyle.THIN, title: '连接', theme: this.theme }) {
            this.fieldRow('内网地址', 'http://192.168.1.10:9999', this.lanText,
              InputType.URL, (v: string) => {
                this.lanText = v
              })
            this.fieldRow('外网地址', 'https://example.com:9999', this.wanText,
              InputType.URL, (v: string) => {
                this.wanText = v
              })
            this.fieldRow('ApiKey', 'Stash 设置 → 安全 → API Key', this.keyText,
              InputType.Normal, (v: string) => {
                this.keyText = v
              })
          }

          Column() {
            GlassCard({ style: GlassStyle.THIN, title: '请求', theme: this.theme }) {
              this.fieldRow('超时（秒）', '15', this.timeoutText,
                InputType.Number, (v: string) => {
                  this.timeoutText = v
                })
              Text('普通请求使用该超时；扫描 / 刮削等长任务仍按自身超时执行。')
                .fontSize(10).fontColor(this.theme.textSecondary)
                .width('100%').margin({ top: 4 })

              Row() {
                Column() {
                  Text('校验服务器证书（TLS）')
                    .fontSize(14).fontColor(this.theme.textPrimary)
                  Text(this.verifyTls
                    ? '使用系统 CA 校验证书，推荐开启'
                    : '已关闭校验，自签名证书可用；存在中间人风险')
                    .fontSize(10).fontColor(this.theme.textSecondary)
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start).layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: this.verifyTls })
                  .onChange((isOn: boolean) => {
                    this.verifyTls = isOn
                  })
              }
              .width('100%').margin({ top: GAP_M })
            }
          }
          .width('100%').margin({ top: GAP_M })

          Row() {
            Button(this.testing ? '测试中…' : '测试连接')
              .layoutWeight(1).height(44)
              .backgroundColor(this.theme.chipBg)
              .fontColor(this.theme.textPrimary)
              .fontSize(14).borderRadius(RADIUS_CHIP)
              .enabled(!this.testing)
              .onClick(() => {
                tapFeedback()
                this.doTest()
              })
            Blank().width(10)
            Button(this.saving ? '保存中…' : '保存')
              .layoutWeight(1).height(44)
              .backgroundColor(this.theme.brandColor)
              .fontColor(Color.White)
              .fontSize(14).borderRadius(RADIUS_CHIP)
              .enabled(!this.saving)
              .onClick(() => {
                tapFeedback()
                this.doSave()
              })
          }
          .width('100%').margin({ top: GAP_M })

          if (this.status.length > 0) {
            Text(this.status)
              .fontSize(12)
              .fontColor(this.statusError ? '#FFE84026' : '#FF64BB5C')
              .width('100%').margin({ top: GAP_S })
          }

          Text('保存后不需要重新登录，新的地址 / 密钥 / 超时 / TLS 设置会立即用于后续请求。')
            .fontSize(10).fontColor(this.theme.textSecondary)
            .width('100%').margin({ top: GAP_M })
        }
        .width('100%').padding({ left: PAD_PAGE, right: PAD_PAGE, top: 12, bottom: 32 })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1).width('100%').scrollBar(BarState.Off)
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