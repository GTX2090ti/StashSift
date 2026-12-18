/**
 * StashSift — L10n（ArkTS 原生）
 *
 * 字典 key 直接使用中文源文案，未翻译的条目回退中文。
 * 切换语言时通过 AppStorage('langVersion') 通知页面重建。
 */
import { i18n } from '@kit.LocalizationKit'
import { EN, JA } from './L10nTables'

export enum AppLanguage {
  SYSTEM = 'system',
  ZH = 'zh',
  EN = 'en',
  JA = 'ja'
}

export class L10n {
  static preference: AppLanguage = AppLanguage.SYSTEM

  /** 跟随系统时解析出实际语言代码 */
  private static systemCode(): string {
    try {
      const lang: string = i18n.System.getSystemLanguage()
      const low: string = lang.toLowerCase()
      if (low.indexOf('ja') === 0) {
        return 'ja'
      }
      if (low.indexOf('en') === 0) {
        return 'en'
      }
      return 'zh'
    } catch (e) {
      return 'zh'
    }
  }

  static translate(source: string): string {
    let code: string = 'zh'
    if (L10n.preference === AppLanguage.SYSTEM) {
      code = L10n.systemCode()
    } else if (L10n.preference === AppLanguage.EN) {
      code = 'en'
    } else if (L10n.preference === AppLanguage.JA) {
      code = 'ja'
    }
    if (code === 'en') {
      const v: string | undefined = EN[source]
      return v === undefined ? source : v
    }
    if (code === 'ja') {
      const v: string | undefined = JA[source]
      return v === undefined ? source : v
    }
    return source
  }

  /** 应用语言并通知界面重建 */
  static apply(pref: AppLanguage): void {
    L10n.preference = pref
    try {
      AppStorage.setOrCreate('langVersion', Date.now())
    } catch (e) {
      console.error('[L10n] publish langVersion failed')
    }
  }

  static fromCode(code: string): AppLanguage {
    if (code === 'zh') {
      return AppLanguage.ZH
    }
    if (code === 'en') {
      return AppLanguage.EN
    }
    if (code === 'ja') {
      return AppLanguage.JA
    }
    return AppLanguage.SYSTEM
  }
}