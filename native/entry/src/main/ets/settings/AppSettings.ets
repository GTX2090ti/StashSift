/**
 * StashSift — AppSettings（ArkTS 原生）
 */
import { preferences } from '@kit.ArkData'
import { common, ConfigurationConstant } from '@kit.AbilityKit'
import { Profile, ProfileDto } from '../models/Models'
import { FavoritesCache } from '../common/FavoritesCache'
import { ListCache } from '../common/ListCache'
import { CacheRegistry } from '../common/CacheRegistry'

export enum Appearance {
  SYSTEM = 'system',
  LIGHT = 'light',
  DARK = 'dark'
}

export enum AddrSlot {
  LAN = 'lan',
  WAN = 'wan'
}

export class AppSettings {
  static instance: AppSettings = new AppSettings()

  private prefs: preferences.Preferences | null = null
  private abilityContext: common.UIAbilityContext | null = null

  profiles: Profile[] = []
  currentProfileName: string = ''
  appearance: Appearance = Appearance.SYSTEM
  /** 界面语言：system / zh / en / ja（由 EntryAbility 同步给 L10n） */
  language: string = 'system'
  activeSlot: AddrSlot = AddrSlot.LAN
  /** 网络策略：auto 自动 / lan 锁定内网 / wan 锁定外网 */
  networkMode: string = 'auto'
  /** 刮削器索引源：default 官方 CommunityScrapers / custom 自定义 index.yml */
  scraperSourceMode: string = 'default'
  /** 自定义索引源地址（已去首尾空格） */
  scraperSourceCustom: string = ''
  safeMode: boolean = false
  biometricLock: boolean = false
  /** 普通 GraphQL 请求的默认超时（秒）；长任务（>=60s）仍用调用方自己的值 */
  requestTimeoutSec: number = 15
  /** HTTPS 是否校验服务器证书；关闭用于自签名证书 */
  verifyTls: boolean = true
  unlockedThisSession: boolean = false
  storageAvailable: boolean = true
  loaded: boolean = false

  private static readonly STORE_NAME: string = 'stashgo_settings'

  init(context: common.UIAbilityContext): void {
    this.abilityContext = context
  }

  /** 系统当前是否深色（用于「跟随系统」，由 EntryAbility 发布到 AppStorage） */
  systemIsDark(): boolean {
    const v: boolean | undefined = AppStorage.get<boolean>('systemDark')
    if (v !== undefined) {
      return v
    }
    if (this.abilityContext === null) {
      return false
    }
    try {
      const mode: ConfigurationConstant.ColorMode | undefined = this.abilityContext.config.colorMode
      return mode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK
    } catch (e) {
      return false
    }
  }

  /**
   * 让应用色彩模式跟随主题。
   * 系统据此自动决定状态栏/导航栏图标颜色（深色→白图标，浅色→黑图标），
   * 比单独设 statusBarContentColor 更可靠。
   */
  applyColorMode(dark: boolean): void {
    if (this.abilityContext === null) {
      return
    }
    try {
      const appCtx = this.abilityContext.getApplicationContext()
      appCtx.setColorMode(dark
        ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK
        : ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)
    } catch (e) {
      console.error('[AppSettings] setColorMode failed')
    }
  }

  get currentProfile(): Profile | null {
    if (this.profiles.length === 0) {
      return null
    }
    for (let i = 0; i < this.profiles.length; i++) {
      if (this.profiles[i].name === this.currentProfileName) {
        return this.profiles[i]
      }
    }
    return this.profiles[0]
  }

  get hasProfile(): boolean {
    const p: Profile | null = this.currentProfile
    if (p === null) {
      return false
    }
    return AppSettings.normalizeBase(p.lanUrl).length > 0 ||
      AppSettings.normalizeBase(p.wanUrl).length > 0
  }

  get lanUrl(): string {
    const p: Profile | null = this.currentProfile
    return p === null ? '' : AppSettings.normalizeBase(p.lanUrl)
  }

  get wanUrl(): string {
    const p: Profile | null = this.currentProfile
    return p === null ? '' : AppSettings.normalizeBase(p.wanUrl)
  }

  /** 手动指定内外网（自动切换用） */
  setSlot(slot: AddrSlot): void {
    this.activeSlot = slot
  }

  /** 保存刮削器索引源选择：default 官方 / custom 自定义；custom 为空时强制回默认 */
  async setScraperSource(mode: string, custom: string): Promise<void> {
    const c: string = custom.trim()
    if (mode === 'custom' && c.length > 0) {
      this.scraperSourceMode = 'custom'
      this.scraperSourceCustom = c
    } else {
      this.scraperSourceMode = 'default'
      this.scraperSourceCustom = c
    }
    await this.flush()
  }

  /** 设置网络策略：auto / lan / wan；锁定后自动探测不再改地址 */
  async setNetworkMode(mode: string): Promise<void> {
    if (mode !== 'auto' && mode !== 'lan' && mode !== 'wan') {
      return
    }
    this.networkMode = mode
    if (mode === 'lan') {
      this.activeSlot = AddrSlot.LAN
    } else if (mode === 'wan') {
      this.activeSlot = AddrSlot.WAN
    }
    await this.flush()
  }

  /** 档案改名：重名或空名返回 false；当前档案同步改名 */
  async renameProfile(oldName: string, newName: string): Promise<boolean> {
    const name: string = newName.trim()
    if (name.length === 0) {
      return false
    }
    if (name === oldName) {
      return true
    }
    for (let i = 0; i < this.profiles.length; i++) {
      if (this.profiles[i].name === name) {
        return false
      }
    }
    for (let i = 0; i < this.profiles.length; i++) {
      if (this.profiles[i].name === oldName) {
        this.profiles[i].name = name
        if (this.currentProfileName === oldName) {
          this.currentProfileName = name
        }
        await this.flush()
        return true
      }
    }
    return false
  }

  /** 当前是否在用内网 */
  isLan(): boolean {
    return this.activeSlot === AddrSlot.LAN
  }
  get baseUrl(): string {
    const cur: string = this.activeSlot === AddrSlot.LAN ? this.lanUrl : this.wanUrl
    if (cur.length > 0) {
      return cur
    }
    const other: string = this.activeSlot === AddrSlot.LAN ? this.wanUrl : this.lanUrl
    if (other.length > 0) {
      this.activeSlot = this.activeSlot === AddrSlot.LAN ? AddrSlot.WAN : AddrSlot.LAN
    }
    return other
  }

  get apiKey(): string {
    const p: Profile | null = this.currentProfile
    return p === null ? '' : p.apiKey
  }

  get profileName(): string {
    const p: Profile | null = this.currentProfile
    return p === null ? '' : p.name
  }

  static normalizeBase(base: string): string {
    let s: string = base === null || base === undefined ? '' : base.trim()
    if (s.length === 0) {
      return ''
    }
    if (s.indexOf('://') < 0) {
      s = 'http://' + s
    }
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1)
    }
    return s
  }

  async load(): Promise<void> {
    try {
      if (this.abilityContext === null) {
        this.storageAvailable = false
        this.loaded = true
        return
      }
      this.prefs = await preferences.getPreferences(this.abilityContext, AppSettings.STORE_NAME)
      const raw: preferences.ValueType = await this.prefs.get('profiles_v1', '')
      const rawStr: string = raw as string
      if (rawStr.length > 0) {
        const arr = JSON.parse(rawStr) as ProfileDto[]
        const list: Profile[] = []
        for (let i = 0; i < arr.length; i++) {
          list.push(Profile.fromDto(arr[i]))
        }
        this.profiles = list
      }
      const cur: preferences.ValueType = await this.prefs.get('current_profile', '')
      const curStr: string = cur as string
      if (curStr.length > 0) {
        this.currentProfileName = curStr
      } else if (this.profiles.length > 0) {
        this.currentProfileName = this.profiles[0].name
      }
      const ap: preferences.ValueType = await this.prefs.get('appearance', 'system')
      const apStr: string = ap as string
      if (apStr === 'light') {
        this.appearance = Appearance.LIGHT
      } else if (apStr === 'dark') {
        this.appearance = Appearance.DARK
      } else {
        this.appearance = Appearance.SYSTEM
      }
      const slot: preferences.ValueType = await this.prefs.get('active_slot', 'lan')
      this.activeSlot = (slot as string) === 'wan' ? AddrSlot.WAN : AddrSlot.LAN
      const mode: preferences.ValueType = await this.prefs.get('network_mode', 'auto')
      const modeStr: string = mode as string
      this.networkMode = (modeStr === 'lan' || modeStr === 'wan') ? modeStr : 'auto'
      const ssm: preferences.ValueType = await this.prefs.get('scraper_source_mode', 'default')
      this.scraperSourceMode = (ssm as string) === 'custom' ? 'custom' : 'default'
      const ssc: preferences.ValueType = await this.prefs.get('scraper_source_custom', '')
      this.scraperSourceCustom = (ssc as string).trim()
      // 自定义档没有地址时回退默认，避免下次进入请求空索引
      if (this.scraperSourceMode === 'custom' && this.scraperSourceCustom.length === 0) {
        this.scraperSourceMode = 'default'
      }
      const lang: preferences.ValueType = await this.prefs.get('language', 'system')
      const langStr: string = lang as string
      this.language = (langStr === 'zh' || langStr === 'en' || langStr === 'ja') ? langStr : 'system'
      const safe: preferences.ValueType = await this.prefs.get('safe_mode', false)
      this.safeMode = safe as boolean
      const bio: preferences.ValueType = await this.prefs.get('biometric_lock', false)
      this.biometricLock = bio as boolean
      // v1.0.51 新增：旧存档没有这两个键时用默认值（15s / 校验证书）
      const timeout: preferences.ValueType = await this.prefs.get('request_timeout_sec', 15)
      const timeoutNum: number = timeout as number
      this.requestTimeoutSec = timeoutNum > 0 ? Math.floor(timeoutNum) : 15
      const tls: preferences.ValueType = await this.prefs.get('verify_tls', true)
      this.verifyTls = tls as boolean
      this.storageAvailable = true
    } catch (e) {
      this.storageAvailable = false
      this.profiles = []
    }
    this.loaded = true
  }

  /** 服务器可能变了：作废所有进程内数据缓存（列表 / 收藏 / picker 候选 / 各独立页） */
  private invalidateCaches(): void {
    FavoritesCache.clear()
    ListCache.clear()
    // PickCache 与批次 3 各页缓存都通过 CacheRegistry 注册清理，
    // 避免 AppSettings → OptionCache/页面 的循环依赖。
    CacheRegistry.clearAll()
  }

  async upsertProfile(p: Profile): Promise<void> {
    // 档案可能换了服务器地址 / ApiKey：收藏页缓存作废
    this.invalidateCaches()
    let found: boolean = false
    for (let i = 0; i < this.profiles.length; i++) {
      if (this.profiles[i].name === p.name) {
        this.profiles[i] = p
        found = true
        break
      }
    }
    if (!found) {
      this.profiles.push(p)
    }
    if (this.currentProfileName.length === 0) {
      this.currentProfileName = p.name
    }
    await this.flush()
  }

  async removeProfile(name: string): Promise<void> {
    // 档案被删：收藏缓存作废
    this.invalidateCaches()
    const list: Profile[] = []
    for (let i = 0; i < this.profiles.length; i++) {
      if (this.profiles[i].name !== name) {
        list.push(this.profiles[i])
      }
    }
    this.profiles = list
    if (this.currentProfileName === name) {
      this.currentProfileName = this.profiles.length > 0 ? this.profiles[0].name : ''
    }
    await this.flush()
  }

  async switchTo(name: string): Promise<void> {
    // 切换服务器档案：旧档案的收藏数据不能带到新档案
    this.invalidateCaches()
    this.currentProfileName = name
    await this.flush()
  }

  /** 更新当前档案的地址与 ApiKey（服务器设置页用，不需要重新登录） */
  async updateCurrentProfile(lanUrl: string, wanUrl: string, apiKey: string): Promise<boolean> {
    // 服务器配置变了：收藏缓存作废，避免显示上一台服务器的数据
    this.invalidateCaches()
    const p: Profile | null = this.currentProfile
    if (p === null) {
      return false
    }
    p.lanUrl = AppSettings.normalizeBase(lanUrl)
    p.wanUrl = AppSettings.normalizeBase(wanUrl)
    p.apiKey = apiKey.trim()
    await this.flush()
    return true
  }

  async flush(): Promise<void> {
    if (!this.storageAvailable || this.prefs === null) {
      return
    }
    try {
      const arr: ProfileDto[] = []
      for (let i = 0; i < this.profiles.length; i++) {
        const p: Profile = this.profiles[i]
        const dto: ProfileDto = {
          'name': p.name,
          'lanUrl': p.lanUrl,
          'wanUrl': p.wanUrl,
          'apiKey': p.apiKey
        }
        arr.push(dto)
      }
      await this.prefs.put('profiles_v1', JSON.stringify(arr))
      await this.prefs.put('current_profile', this.currentProfileName)
      await this.prefs.put('appearance', this.appearance)
      await this.prefs.put('language', this.language)
      await this.prefs.put('active_slot', this.activeSlot)
      await this.prefs.put('network_mode', this.networkMode)
      await this.prefs.put('scraper_source_mode', this.scraperSourceMode)
      await this.prefs.put('scraper_source_custom', this.scraperSourceCustom)
      await this.prefs.put('safe_mode', this.safeMode)
      await this.prefs.put('biometric_lock', this.biometricLock)
      await this.prefs.put('request_timeout_sec', this.requestTimeoutSec)
      await this.prefs.put('verify_tls', this.verifyTls)
      await this.prefs.flush()
    } catch (e) {
      this.storageAvailable = false
    }
  }

  /** 读取任意字符串配置（搜索历史、发布记录缓存等） */
  async getString(key: string, def: string): Promise<string> {
    if (this.prefs === null) {
      return def
    }
    try {
      const v: preferences.ValueType = await this.prefs.get(key, def)
      return typeof v === 'string' ? v as string : def
    } catch (e) {
      return def
    }
  }

  /** 写入任意字符串配置 */
  async setString(key: string, value: string): Promise<void> {
    if (!this.storageAvailable || this.prefs === null) {
      return
    }
    try {
      await this.prefs.put(key, value)
      await this.prefs.flush()
    } catch (e) {
    }
  }
}
