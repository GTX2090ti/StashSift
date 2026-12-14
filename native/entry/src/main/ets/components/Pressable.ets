/**
 * StashSift — 按下反馈包装
 *
 * 包一层即可获得「按压缩小变淡、松手回弹」的反馈；
 * haptic = true 时的轻震在手指抬起（TouchType.Up）时触发：
 * 这样即使内容本身还有 bindMenu / bindPopup 等点击手势（父层的 onClick 会被子层手势抢走），
 * 震动依然可靠，且不会和 onClick 重复触发。
 *
 * 用法：
 *   Pressable({ onTap: () => this.doX(), haptic: true }) {
 *     Text('收藏')...
 *   }
 */
import { tapFeedback } from '../common/Haptics'

@Builder
function emptyBuilder() {
}

@Component
export struct Pressable {
  /** 点击回调（原 onClick 的逻辑原样搬进来） */
  onTap: () => void = () => {
  }
  /** 点击是否轻震一下（默认关；操作类按钮才开） */
  haptic: boolean = false
  /** 是否启用长按（长按后松手不再触发 onTap） */
  longPressEnabled: boolean = false
  /** 长按回调 */
  onLongPress: () => void = () => {}
  private longPressFired: boolean = false
  /** 按下时缩放（默认 0.92） */
  pressScale: number = 0.92
  /** 按下时不透明度（默认 0.7） */
  pressOpacity: number = 0.7
  /**
   * 外层在 Row/Column 里占的 layoutWeight（默认 0 = 不参与权重分配）。
   * 原先写在内层元素上的 layoutWeight 需要挪到这里，否则包裹后布局会变。
   */
  weight: number = 0
  /** layoutWeight 场景下，原先写在内层元素上的左右外边距需要挪到这里 */
  marginLeft: number = 0
  marginRight: number = 0
  /** 内容 */
  @BuilderParam content: () => void = emptyBuilder
  /** 按压中 */
  @State pressed: boolean = false

  build() {
    Column() {
      this.content()
    }
    .layoutWeight(this.weight)
    .margin({ left: this.marginLeft, right: this.marginRight })
    .scale({ x: this.pressed ? this.pressScale : 1, y: this.pressed ? this.pressScale : 1 })
    .opacity(this.pressed ? this.pressOpacity : 1)
    .onTouch((e: TouchEvent) => {
      if (e.type === TouchType.Down) {
        this.pressed = true
      } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
        this.pressed = false
        if (e.type === TouchType.Up && this.haptic) {
          tapFeedback()
        }
      }
    })
    .gesture(
      LongPressGesture({ repeat: false, duration: 400 })
        .onAction(() => {
          if (this.longPressEnabled) {
            this.longPressFired = true
            this.onLongPress()
          }
        })
    )
    .onClick(() => {
      if (this.longPressFired) {
        this.longPressFired = false
        return
      }
      this.onTap()
    })
  }
}
