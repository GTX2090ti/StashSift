/**
 * StashSift — 悬浮胶囊底部导航（公共组件）
 *
 * isRoot = true  用于主页：点击其它标签走 pushUrl（主页始终在栈底）
 * isRoot = false 用于其它标签页：点主页走 back()，点其它标签走 replaceUrl（避免栈无限增长）
 */
import { router } from '@kit.ArkUI'
import { GlassTheme, GLASS_THEME_LIGHT } from '../common/GlassUtils'
import {
  DOCK_H, DOCK_ITEM_W, DOCK_ITEM_H, DOCK_ICON, DOCK_LABEL,
  DOCK_MARGIN, RADIUS_DOCK, PAD_PAGE, GAP_XS
} from '../common/Responsive'
import { L10n } from '../settings/L10n'
import {
  L10N_KEY_TAB_FAVORITES,
  L10N_KEY_TAB_HOME,
  L10N_KEY_TAB_LIBRARY,
  L10N_KEY_TAB_SCENES,
  L10N_KEY_TAB_SETTINGS
} from '../common/L10nKeys'
import { Pressable } from './Pressable'

@Component
export struct GlassDock {
  /** 当前选中项：0 主页 / 1 短片 / 2 收藏 / 3 资料库 / 4 设置 */
  @Prop current: number = 0
  @Prop isRoot: boolean = false
  @Prop theme: GlassTheme = GLASS_THEME_LIGHT
  @StorageProp('winWidthVp') winW: number = 360
  /** 语言版本：切换语言后底栏文字立即重建 */
  @StorageProp('langVersion') langVersion: number = 0

  private icons: Resource[] = [
    $r('sys.symbol.house'),
    $r('sys.symbol.film'),
    $r('sys.symbol.star'),
    $r('sys.symbol.book'),
    $r('sys.symbol.gearshape')
  ]
  private titles: string[] = [
    L10N_KEY_TAB_HOME,
    L10N_KEY_TAB_SCENES,
    L10N_KEY_TAB_FAVORITES,
    L10N_KEY_TAB_LIBRARY,
    L10N_KEY_TAB_SETTINGS
  ]
  private routes: string[] = [
    'pages/HomePage',
    'pages/SceneListPage',
    'pages/FavoritesPage',
    'pages/LibraryPage',
    'pages/SettingsPage'
  ]

  private go(index: number): void {
    if (index === this.current) {
      return
    }
    // 目标 tab 已经在路由栈里（例如从主页 push 过短片页后又进了详情）：
    // back 到那一层复用已有页面实例，不销毁重建。
    if (this.backToExisting(this.routes[index])) {
      return
    }
    if (!this.isRoot && index === 0) {
      // 标签页返回主页：首页始终在栈底
      router.back()
      return
    }
    if (this.isRoot) {
      router.pushUrl({ url: this.routes[index] })
    } else {
      router.replaceUrl({ url: this.routes[index] })
    }
  }

  /**
   * 目标页已在路由栈中时 back 回去复用实例，返回是否已处理。
   * 用 UIContext 的 Router：全局 router.getStateByUrl / back(url) 从 API 18 起已废弃，
   * 用全局版会新增编译告警。查不到栈信息（或取不到 UIContext）时返回 false，走原来的跳转逻辑。
   */
  private backToExisting(target: string): boolean {
    try {
      const uiRouter = this.getUIContext().getRouter()
      if (uiRouter.getStateByUrl(target).length === 0) {
        return false
      }
      uiRouter.back({ url: target })
      return true
    } catch (e) {
      console.error('[GlassDock] stack lookup failed: ' + (e as Error).message)
      return false
    }
  }

  @Builder
  navItem(index: number) {
    Pressable({
      onTap: () => {
        this.go(index)
      },
      haptic: true
    }) {
      Column() {
        SymbolGlyph(this.icons[index])
          .fontSize(DOCK_ICON)
          .fontColor([this.current === index ? this.theme.brandColor : this.theme.textSecondary])
        Text(L10n.translate(this.titles[index]))
          .fontSize(DOCK_LABEL)
          .fontColor(this.current === index ? this.theme.brandColor : this.theme.textSecondary)
          .margin({ top: GAP_XS / 2 })
      }
      .width(DOCK_ITEM_W)
      .height(DOCK_ITEM_H)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(DOCK_ITEM_H / 2)
      .backgroundColor(this.current === index ? this.theme.chipBg : Color.Transparent)
    }
  }

  build() {
    Column() {
      // 语言切换广播：读取 langVersion 让底栏在切语言时重建
      Text(this.langVersion >= 0 ? '' : '').fontSize(0).height(0).width(0)
      Stack({ alignContent: Alignment.TopStart }) {
        Row() {
          this.navItem(0)
          this.navItem(1)
          this.navItem(2)
          this.navItem(3)
          this.navItem(4)
        }
        .width('100%')
        .height(DOCK_H)
        .padding({ left: GAP_XS, right: GAP_XS })
        .justifyContent(FlexAlign.SpaceEvenly)

        // 顶部 1vp 高光（玻璃上边缘反光）
        Row()
          .width('100%')
          .height(1)
          .linearGradient({
            angle: 90,
            colors: [['#00FFFFFF', 0.0], [this.theme.cardEdgeHi, 0.5], ['#00FFFFFF', 1.0]]
          })
          .hitTestBehavior(HitTestMode.None)
      }
      .width('100%')
      .height(DOCK_H)
      .backgroundColor(this.theme.dockBg)
      .borderRadius(RADIUS_DOCK)
      .border({ width: 1, color: this.theme.cardBorder })
      .backgroundEffect({ radius: 30, saturation: 1.35 })
      .shadow({ radius: 24, color: this.theme.cardShadow })
      .clip(true)
    }
    .width('100%')
    .padding({ left: PAD_PAGE, right: PAD_PAGE })
    .margin({ bottom: DOCK_MARGIN })
  }
}
