/**
 * StashSift — 资料库（ArkTS 原生）
 */
import { router } from '@kit.ArkUI'
import { GlassCard } from '../components/GlassCard'
import { GlassNavBar } from '../components/GlassNavBar'
import { GlassDock } from '../components/GlassDock'
import { GlassStyle, GlassTheme, GLASS_THEME_LIGHT, GlassBackdrop, currentGlassTheme, currentBackdrop, buildMaterial } from '../common/GlassUtils'
import { L10n } from '../settings/L10n'
import {
  L10N_KEY_LIBRARY_DEDUPE,
  L10N_KEY_LIBRARY_GROUPS,
  L10N_KEY_LIBRARY_PERFORMERS,
  L10N_KEY_LIBRARY_STUDIOS,
  L10N_KEY_LIBRARY_TAGS
} from '../common/L10nKeys'
import { TextTemplate } from '../common/TextTemplate'
import { Pressable } from '../components/Pressable'
import { StashApi } from '../api/StashApi'
import { AppSettings } from '../settings/AppSettings'
import { SceneFilterState } from '../models/SceneFilter'
import { SCENE_HEALTH_DEFS, SceneHealthDef } from '../models/SceneHealth'

@Entry
@Component
struct LibraryPage {
  @State theme: GlassTheme = currentGlassTheme()
  @State bd: GlassBackdrop = currentBackdrop()
  @State healthCounts: number[] = []
  @State healthLoading: boolean = false
  @State healthError: string = ''
  @StorageProp('langVersion') langVersion: number = 0
  private entries: string[] = [
    L10N_KEY_LIBRARY_PERFORMERS,
    L10N_KEY_LIBRARY_STUDIOS,
    L10N_KEY_LIBRARY_TAGS,
    L10N_KEY_LIBRARY_GROUPS,
    L10N_KEY_LIBRARY_DEDUPE
  ]
  private routes: string[] = [
    'pages/PerformerListPage',
    'pages/StudioListPage',
    'pages/TagsPage',
    'pages/GroupsPage',
    'pages/DedupePage'
  ]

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
    // 从待整理列表返回时数量可能已变化，顺便刷新
    this.loadHealth()
  }

  /** 一请求取回五个分项计数，filter 与短片列表同源 */
  private async loadHealth(): Promise<void> {
    if (this.healthLoading) {
      return
    }
    this.healthLoading = true
    this.healthError = ''
    try {
      const api = new StashApi(AppSettings.instance.baseUrl, AppSettings.instance.apiKey)
      this.healthCounts = await api.sceneHealthCounts(SCENE_HEALTH_DEFS)
    } catch (e) {
      this.healthError = (e as Error).message
      this.healthCounts = []
    }
    this.healthLoading = false
  }

  private countValue(idx: number): number {
    return idx >= 0 && idx < this.healthCounts.length ? this.healthCounts[idx] : -1
  }

  private countText(idx: number): string {
    if (this.healthCounts.length === 0) {
      return this.healthLoading ? '…' : '—'
    }
    return this.countValue(idx).toString()
  }

  /** 进入带预置条件的短片列表：清掉常规筛选，保证列表 = 卡片数字 */
  private openHealth(key: string): void {
    SceneFilterState.instance.reset()
    router.pushUrl({ url: 'pages/SceneListPage', params: { health: key } })
  }
  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      // 语言切换广播：读取 langVersion 让本页在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
    Column() {
      GlassNavBar({
        title: L10n.translate('资料库'),
        theme: this.theme,
        style: GlassStyle.REGULAR
      })

      Scroll() {
        Column() {
          // 待整理体检：分项计数，点按进入带预置条件的短片列表
          Column() {
            GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate('待整理'), theme: this.theme }) {
              Column() {
                if (this.healthError.length > 0) {
                  Row() {
                    Text('计数加载失败：' + this.healthError)
                      .fontSize(11)
                      .fontColor('#FFE84026')
                      .maxLines(2)
                      .layoutWeight(1)
                    Text('重试')
                      .fontSize(12)
                      .fontColor(this.theme.brandColor)
                      .margin({ left: 8 })
                      .onClick(() => {
                        this.loadHealth()
                      })
                  }
                  .width('100%')
                  .margin({ bottom: 4 })
                }

                ForEach(SCENE_HEALTH_DEFS, (def: SceneHealthDef, idx: number) => {
                  Pressable({
                    onTap: () => {
                      this.openHealth(def.key)
                    },
                    pressScale: 0.98,
                    pressOpacity: 0.8
                  }) {
                    Row() {
                      Column() {
                        Text(L10n.translate(def.label))
                          .fontSize(14)
                          .fontColor(this.theme.textPrimary)
                        Text(L10n.translate(def.hint))
                          .fontSize(11)
                          .fontColor(this.theme.textSecondary)
                          .margin({ top: 2 })
                      }
                      .alignItems(HorizontalAlign.Start)
                      .layoutWeight(1)

                      Text(this.countText(idx))
                        .fontSize(18)
                        .fontColor(this.countValue(idx) > 0 ? this.theme.brandColor : this.theme.textSecondary)
                        .margin({ right: 8 })
                      Text('›')
                        .fontSize(18)
                        .fontColor(this.theme.textSecondary)
                    }
                    .width('100%')
                    .padding({ top: 8, bottom: 8 })
                  }
                }, (def: SceneHealthDef) => def.key)
              }
              .width('100%')
            }
          }
          .width('100%')
          .margin({ bottom: 12 })

          ForEach(this.entries, (name: string, idx: number) => {
            Pressable({
              onTap: () => {
                router.pushUrl({ url: this.routes[idx] })
              },
              pressScale: 0.96,
              pressOpacity: 0.8
            }) {
              Column() {
                GlassCard({ style: GlassStyle.REGULAR, title: L10n.translate(name), theme: this.theme }) {
                  Row() {
                    Text(TextTemplate.fill(L10n.translate('进入 {0}'), [L10n.translate(name)]))
                      .fontSize(12)
                      .fontColor(this.theme.textSecondary)
                  }
                  .width('100%')
                }
              }
              .width('100%')
              .margin({ bottom: 12 })
            }
          }, (name: string) => name)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 96 })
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
      GlassDock({ current: 3, isRoot: false, theme: this.theme })
    }
  }
}