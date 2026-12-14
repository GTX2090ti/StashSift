/**
 * StashSift — 版本发布记录
 *
 * 拉取 GitHub Releases 显示更新说明与下载链接；成功后缓存响应，
 * 离线时显示上次缓存。GitHub API 必须带 User-Agent，否则 403。
 */
import { http } from '@kit.NetworkKit'
import { bundleManager } from '@kit.AbilityKit'
import { pasteboard } from '@kit.BasicServicesKit'
import { AppSettings } from '../settings/AppSettings'
import { GlassNavBar } from '../components/GlassNavBar'
import { Pressable } from '../components/Pressable'
import {
  GlassStyle, GlassTheme, GlassBackdrop, currentGlassTheme, currentBackdrop
} from '../common/GlassUtils'
import { PAD_PAGE, RADIUS_CARD, RADIUS_CHIP, GAP_M } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { tapFeedback } from '../common/Haptics'

interface ReleaseAsset {
  name?: string
  browser_download_url?: string
}

interface ReleaseDto {
  tag_name?: string
  name?: string
  published_at?: string
  body?: string
  prerelease?: boolean
  assets?: ReleaseAsset[]
}

const CACHE_KEY: string = 'releases_cache'
const API_URL: string = 'https://api.github.com/repos/GTX2090ti/StashSift/releases?per_page=100'

@Entry
@Component
struct ReleasesPage {
  @State releases: ReleaseDto[] = []
  @State loading: boolean = false
  @State errorText: string = ''
  @State fromCache: boolean = false
  @State versionName: string = ''
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @StorageProp('langVersion') langVersion: number = 0

  aboutToAppear(): void {
    bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION)
      .then((info: bundleManager.BundleInfo) => {
        this.versionName = info.versionName
      })
      .catch((e: Error) => {
        console.error('[ReleasesPage] getBundleInfoForSelf failed: ' + e.message)
      })
    this.load()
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

  /** 先显示缓存，再尝试联网刷新 */
  private async load(): Promise<void> {
    this.loading = true
    this.errorText = ''
    if (this.releases.length === 0) {
      try {
        const cached: string = await AppSettings.instance.getString(CACHE_KEY, '')
        if (cached.length > 0) {
          this.releases = JSON.parse(cached) as ReleaseDto[]
          this.fromCache = true
        }
      } catch (e) {
      }
    }
    const client = http.createHttp()
    try {
      const resp: http.HttpResponse = await client.request(API_URL, {
        method: http.RequestMethod.GET,
        header: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'StashSift-App'
        },
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 30000,
        remoteValidation: 'system'
      })
      if (resp.responseCode !== 200) {
        throw new Error('HTTP ' + resp.responseCode.toString())
      }
      const text: string = resp.result as string
      const list: ReleaseDto[] = JSON.parse(text) as ReleaseDto[]
      this.releases = list
      this.fromCache = false
      await AppSettings.instance.setString(CACHE_KEY, text)
    } catch (e) {
      if (this.releases.length === 0) {
        this.errorText = '加载失败：' + (e as Error).message
      } else {
        this.errorText = '联网刷新失败，显示本地缓存：' + (e as Error).message
      }
    } finally {
      client.destroy()
      this.loading = false
    }
  }

  private tagOf(r: ReleaseDto): string {
    return r.tag_name === undefined || r.tag_name === null ? '' : r.tag_name
  }

  private dateOf(r: ReleaseDto): string {
    const d: string = r.published_at === undefined || r.published_at === null ? '' : r.published_at
    return d.length >= 10 ? d.substring(0, 10) : d
  }

  private isCurrent(r: ReleaseDto): boolean {
    if (this.versionName.length === 0) {
      return false
    }
    const tag: string = this.tagOf(r)
    return tag === 'v' + this.versionName || tag === this.versionName
  }

  private async copy(text: string): Promise<void> {
    try {
      const board = pasteboard.getSystemPasteboard()
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text)
      await board.setData(data)
    } catch (e) {
      console.error('[ReleasesPage] copy failed')
    }
  }

  @Builder
  assetRow(name: string, url: string) {
    Pressable({
      onTap: () => {
        this.copy(url)
      },
      haptic: true
    }) {
      Row() {
        SymbolGlyph($r('sys.symbol.doc_text'))
          .fontSize(15)
          .fontColor([this.theme.brandColor])
          .margin({ right: 6 })
        Text(name)
          .fontSize(11)
          .fontColor(this.theme.brandColor)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('复制链接')
          .fontSize(10)
          .fontColor(this.theme.textSecondary)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
  }

  @Builder
  releaseCard(r: ReleaseDto) {
    Column() {
      Row() {
        Text(this.tagOf(r))
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.theme.textPrimary)
        if (this.isCurrent(r)) {
          Text('当前版本')
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor(this.theme.brandColor)
            .borderRadius(RADIUS_CHIP)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .margin({ left: 6 })
        }
        Blank()
        Text(this.dateOf(r))
          .fontSize(11)
          .fontColor(this.theme.textSecondary)
      }
      .width('100%')

      if (r.body !== undefined && r.body !== null && r.body.length > 0) {
        Text(r.body)
          .fontSize(12)
          .fontColor(this.theme.textSecondary)
          .width('100%')
          .maxLines(10)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 8 })
      }

      if (r.assets !== undefined && r.assets !== null && r.assets.length > 0) {
        Divider().color(this.theme.divider).margin({ top: 6 })
        ForEach(r.assets, (a: ReleaseAsset) => {
          if (a.name !== undefined && a.browser_download_url !== undefined) {
            this.assetRow(a.name, a.browser_download_url)
          }
        }, (a: ReleaseAsset) => a.browser_download_url === undefined ? '' : a.browser_download_url)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(GAP_M)
    .backgroundColor(this.theme.cardBg)
    .borderRadius(RADIUS_CARD)
    .border({ width: 1, color: this.theme.cardBorder })
    .margin({ bottom: 10 })
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      GlassNavBar({
        title: L10n.translate('版本发布'),
        subtitle: this.fromCache ? '本地缓存' : 'GitHub Releases',
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      if (this.loading && this.releases.length === 0) {
        Column() {
          LoadingProgress().width(26).height(26)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.errorText.length > 0 && this.releases.length === 0) {
        Column() {
          Text(this.errorText)
            .fontSize(13)
            .fontColor('#FFE84026')
            .textAlign(TextAlign.Center)
          Button('重试')
            .height(36)
            .fontSize(13)
            .backgroundColor(this.theme.brandColor)
            .fontColor(Color.White)
            .borderRadius(RADIUS_CHIP)
            .margin({ top: 12 })
            .onClick(() => {
              tapFeedback()
              this.load()
            })
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 24, right: 24 })
        .justifyContent(FlexAlign.Center)
      } else {
        if (this.errorText.length > 0) {
          Text(this.errorText)
            .fontSize(11)
            .fontColor('#FFE84026')
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: 4, bottom: 4 })
        }
        Scroll() {
          Column() {
            ForEach(this.releases, (r: ReleaseDto) => {
              this.releaseCard(r)
            }, (r: ReleaseDto) => this.tagOf(r))
          }
          .width('100%')
          .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 6, bottom: 30 })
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
