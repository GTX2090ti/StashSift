/**
 * StashSift — 通用排序条
 *
 * 「[字段 ⌄] [↓ 降序]」两个芯片，所有列表页共用这一份实现。
 * 使用方只需传入选项数组、当前索引、方向覆盖值，以及两个回调。
 */
import { GlassTheme, currentGlassTheme } from '../common/GlassUtils'
import { SortOption, buildSortMenu } from '../common/Sorts'
import { RADIUS_CHIP, GAP_M, GAP_S } from '../common/Responsive'
import { L10n } from '../settings/L10n'
import { Pressable } from './Pressable'

@Component
export struct SortBar {
  @Prop options: SortOption[] = []
  @Prop index: number = 0
  /** 空字符串 = 跟随选项自带的默认方向 */
  @Prop dirOverride: string = ''
  theme: GlassTheme = currentGlassTheme()

  onIndexChange: (idx: number) => void = () => {
  }
  onDirChange: (dir: string) => void = () => {
  }

  /** 当前生效的方向 */
  private currentDir(): string {
    if (this.dirOverride.length > 0) {
      return this.dirOverride
    }
    if (this.options.length === 0 || this.index >= this.options.length) {
      return 'ASC'
    }
    return this.options[this.index].dir
  }

  private currentLabel(): string {
    if (this.options.length === 0 || this.index >= this.options.length) {
      return ''
    }
    return L10n.translate(this.options[this.index].label)
  }

  build() {
    Row() {
      // 排序字段（bindMenu 留在内层，Pressable 只负责按压态与震动）
      Pressable({ haptic: true }) {
        Row() {
          Text(this.currentLabel())
            .fontSize(12)
            .fontColor(this.theme.textPrimary)
          SymbolGlyph($r('sys.symbol.chevron_down'))
            .fontSize(10)
            .fontColor([this.theme.textSecondary])
        }
        .padding({ left: GAP_M, right: GAP_S, top: 7, bottom: 7 })
        .backgroundColor(this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .margin({ right: 6 })
        .bindMenu(buildSortMenu(this.options, this.index, this.theme, (idx: number) => {
          this.onIndexChange(idx)
        }))
      }

      // 排序方向
      Pressable({
        onTap: () => {
          this.onDirChange(this.currentDir() === 'DESC' ? 'ASC' : 'DESC')
        },
        haptic: true
      }) {
        Text(this.currentDir() === 'DESC' ? L10n.translate('↓ 降序') : L10n.translate('↑ 升序'))
          .fontSize(12)
          .fontColor(this.theme.brandColor)
          .padding({ left: GAP_M, right: GAP_M, top: 7, bottom: 7 })
          .backgroundColor(this.theme.chipBg)
          .borderRadius(RADIUS_CHIP)
      }
    }
  }
}
