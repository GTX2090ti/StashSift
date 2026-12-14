/**
 * StashSift — 多选底部操作条
 *
 * 与短片列表的批量栏同一视觉：玻璃胶囊 + 横向可滚动按钮。
 * 页面只负责维护 selected，按钮含义由 actions 决定。
 */
import { GlassTheme, currentGlassTheme } from '../common/GlassUtils'
import { Pressable } from './Pressable'
import { RADIUS_CHIP } from '../common/Responsive'

export class BatchAction {
  key: string = ''
  label: string = ''
  enabled: boolean = true

  constructor(key: string, label: string, enabled: boolean = true) {
    this.key = key
    this.label = label
    this.enabled = enabled
  }
}

@Component
export struct BatchSelectBar {
  @Prop actions: BatchAction[] = []
  @Prop count: number = 0
  @Prop theme: GlassTheme = currentGlassTheme()
  onAction: (key: string) => void = () => {}

  build() {
    Row() {
      Scroll() {
        Row() {
          Text('已选 ' + this.count.toString())
            .fontSize(12)
            .fontColor(this.theme.textPrimary)
            .padding({ left: 10, right: 8, top: 6, bottom: 6 })
          ForEach(this.actions, (a: BatchAction) => {
            Pressable({
              onTap: () => {
                if (a.enabled) {
                  this.onAction(a.key)
                }
              },
              haptic: a.enabled
            }) {
              Text(a.label)
                .fontSize(11)
                .fontColor(a.enabled ? this.theme.textPrimary : this.theme.textSecondary)
                .opacity(a.enabled ? 1 : 0.45)
                .backgroundColor(this.theme.chipBg)
                .borderRadius(RADIUS_CHIP)
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .margin({ right: 6 })
                .height(28)
                .textAlign(TextAlign.Center)
            }
          }, (a: BatchAction) => a.key)
        }
        .height(44)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 8, right: 8 })
      }
      .height(44)
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
    .height(44)
    .backgroundColor(this.theme.cardBg)
    .backgroundEffect({ radius: 30, saturation: 1.35 })
    .borderRadius(22)
    .border({ width: 1, color: this.theme.cardBorder })
    .shadow({ radius: 24, color: this.theme.cardShadow })
  }
}
