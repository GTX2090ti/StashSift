/**
 * StashSift — 批量编辑面板（收藏 / 评分 / 整理状态）
 *
 * favorite: -1 不改、0 取消收藏、1 收藏；rating100: -1 不改、0 清除、20~100 评分；
 * organized: -1 不改、0 标记未整理、1 标记已整理。
 */
import { GlassTheme, currentGlassTheme } from '../common/GlassUtils'
import { Pressable } from './Pressable'
import { PAD_PAGE, RADIUS_CHIP } from '../common/Responsive'
import { TextTemplate } from '../common/TextTemplate'
import { L10n } from '../settings/L10n'
import { tapFeedback } from '../common/Haptics'

@Component
export struct BatchEditSheet {
  @Prop count: number = 0
  @Prop theme: GlassTheme = currentGlassTheme()
  @Prop busy: boolean = false
  /** 是否提供收藏项（合集没有 favorite 字段） */
  @Prop allowFavorite: boolean = true
  /** 是否提供评分项（标签暂不支持评分） */
  @Prop allowRating: boolean = true
  /** 是否提供整理状态项（只有短片支持） */
  @Prop allowOrganized: boolean = false
  onClose: () => void = () => {}
  onApply: (favorite: number, rating100: number) => void = () => {}
  /** 整理状态单独回调：只有 allowOrganized 且真的选了才触发 */
  onApplyOrganized: (organized: number) => void = () => {}
  @State favorite: number = -1
  @State rating100: number = -1
  @State organized: number = -1

  @Builder
  choiceChip(label: string, active: boolean, onTap: () => void) {
    Pressable({
      onTap: onTap,
      haptic: true
    }) {
      Text(label)
        .fontSize(12)
        .fontColor(active ? Color.White : this.theme.textPrimary)
        .backgroundColor(active ? this.theme.brandColor : this.theme.chipBg)
        .borderRadius(RADIUS_CHIP)
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .margin({ right: 6, bottom: 6 })
    }
  }

  build() {
    Column() {
      Row() {
        Text(this.count > 0
          ? TextTemplate.fill(L10n.translate('批量编辑（{0} 项）'), [this.count.toString()])
          : L10n.translate('批量编辑'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.theme.textPrimary)
        Blank()
        Pressable({
          onTap: () => {
            this.onClose()
          },
          haptic: true
        }) {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(18)
            .fontColor([this.theme.textPrimary])
            .padding(6)
        }
      }
      .width('100%')
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 14, bottom: 8 })

      Scroll() {
        Column() {
          if (this.allowFavorite) {
            Text(L10n.translate('收藏'))
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
              .width('100%')
              .margin({ bottom: 6 })
            Flex({ wrap: FlexWrap.Wrap }) {
              this.choiceChip(L10n.translate('设为收藏'), this.favorite === 1, () => {
                this.favorite = 1
              })
              this.choiceChip(L10n.translate('取消收藏'), this.favorite === 0, () => {
                this.favorite = 0
              })
              this.choiceChip(L10n.translate('不改动'), this.favorite === -1, () => {
                this.favorite = -1
              })
            }
            .width('100%')
          }

          if (this.allowRating) {
          Text(L10n.translate('评分'))
            .fontSize(12)
            .fontColor(this.theme.textSecondary)
            .width('100%')
            .margin({ top: 10, bottom: 6 })
          Flex({ wrap: FlexWrap.Wrap }) {
            this.choiceChip(L10n.translate('不改动'), this.rating100 === -1, () => {
              this.rating100 = -1
            })
            this.choiceChip('★ 1', this.rating100 === 20, () => {
              this.rating100 = 20
            })
            this.choiceChip('★ 2', this.rating100 === 40, () => {
              this.rating100 = 40
            })
            this.choiceChip('★ 3', this.rating100 === 60, () => {
              this.rating100 = 60
            })
            this.choiceChip('★ 4', this.rating100 === 80, () => {
              this.rating100 = 80
            })
            this.choiceChip('★ 5', this.rating100 === 100, () => {
              this.rating100 = 100
            })
            this.choiceChip(L10n.translate('清除评分'), this.rating100 === 0, () => {
              this.rating100 = 0
            })
          }
          .width('100%')
          }

          if (this.allowOrganized) {
            Text(L10n.translate('整理状态'))
              .fontSize(12)
              .fontColor(this.theme.textSecondary)
              .width('100%')
              .margin({ top: 10, bottom: 6 })
            Flex({ wrap: FlexWrap.Wrap }) {
              this.choiceChip(L10n.translate('不改动'), this.organized === -1, () => {
                this.organized = -1
              })
              this.choiceChip(L10n.translate('标记已整理'), this.organized === 1, () => {
                this.organized = 1
              })
              this.choiceChip(L10n.translate('标记未整理'), this.organized === 0, () => {
                this.organized = 0
              })
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      Row() {
        Text(this.favorite === -1 && this.rating100 === -1 && this.organized === -1
          ? L10n.translate('未选择改动') : L10n.translate('将应用到选中项'))
          .fontSize(12)
          .fontColor(this.theme.textSecondary)
          .layoutWeight(1)
        Button(L10n.translate('取消'))
          .height(34)
          .fontSize(13)
          .backgroundColor(this.theme.chipBg)
          .fontColor(this.theme.textPrimary)
          .borderRadius(RADIUS_CHIP)
          .onClick(() => {
            tapFeedback()
            this.onClose()
          })
        Button(this.busy ? L10n.translate('处理中…') : L10n.translate('应用'))
          .height(34)
          .fontSize(13)
          .backgroundColor(this.theme.brandColor)
          .fontColor(Color.White)
          .borderRadius(RADIUS_CHIP)
          .margin({ left: 8 })
          .enabled(!this.busy && (this.favorite >= 0 || this.rating100 >= 0 || this.organized >= 0))
          .onClick(() => {
            tapFeedback()
            if (this.favorite >= 0 || this.rating100 >= 0) {
              this.onApply(this.favorite, this.rating100)
            }
            if (this.organized >= 0) {
              this.onApplyOrganized(this.organized)
            }
          })
      }
      .width('100%')
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 8, bottom: 16 })
    }
    .width('100%')
    .backgroundColor(this.theme.cardBg)
    .borderRadius({ topLeft: 20, topRight: 20 })
    .shadow({ radius: 24, color: this.theme.cardShadow })
  }
}
