/**
 * StashSift — 通用单选面板（合并目标选择等）
 */
import { GlassTheme, currentGlassTheme } from '../common/GlassUtils'
import { Pressable } from './Pressable'
import { PAD_PAGE, RADIUS_CHIP, GAP_M } from '../common/Responsive'
import { tapFeedback } from '../common/Haptics'
import { L10n } from '../settings/L10n'

export class PickerItem {
  id: string = ''
  name: string = ''
  subtitle: string = ''

  constructor(id: string, name: string, subtitle: string = '') {
    this.id = id
    this.name = name
    this.subtitle = subtitle
  }
}

@Component
export struct PickerSheet {
  @Prop title: string = ''
  @Prop items: PickerItem[] = []
  @Prop theme: GlassTheme = currentGlassTheme()
  @Prop confirming: boolean = false
  onClose: () => void = () => {}
  onConfirm: (id: string) => void = () => {}
  @State query: string = ''
  @State pickedId: string = ''

  private filtered(): PickerItem[] {
    const q: string = this.query.trim().toLowerCase()
    if (q.length === 0) {
      return this.items
    }
    const out: PickerItem[] = []
    for (let i = 0; i < this.items.length; i++) {
      const it: PickerItem = this.items[i]
      if (it.name.toLowerCase().includes(q)) {
        out.push(it)
      }
    }
    return out
  }

  build() {
    Column() {
      Row() {
        Text(this.title)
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

      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(14)
          .fontColor([this.theme.textSecondary])
          .margin({ right: 6 })
        TextInput({ text: this.query, placeholder: L10n.translate('搜索') })
          .layoutWeight(1)
          .fontSize(13)
          .height(30)
          .backgroundColor(Color.Transparent)
          .placeholderColor(this.theme.textSecondary)
          .fontColor(this.theme.textPrimary)
          .onChange((v: string) => {
            this.query = v
          })
      }
      .width('100%')
      .height(38)
      .padding({ left: GAP_M, right: GAP_M })
      .backgroundColor(this.theme.chipBg)
      .borderRadius(RADIUS_CHIP)
      .margin({ left: PAD_PAGE, right: PAD_PAGE, bottom: 8 })

      if (this.items.length === 0) {
        Column() {
          Text(L10n.translate('没有可选项')).fontSize(13).fontColor(this.theme.textSecondary)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 4 }) {
          ForEach(this.filtered(), (it: PickerItem) => {
            ListItem() {
              Pressable({
                onTap: () => {
                  this.pickedId = it.id
                }
              }) {
                Row() {
                  Column() {
                    Text(it.name.length === 0 ? L10n.translate('（无名）') : it.name)
                      .fontSize(13)
                      .fontColor(this.theme.textPrimary)
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .width('100%')
                    if (it.subtitle.length > 0) {
                      Text(it.subtitle)
                        .fontSize(10)
                        .fontColor(this.theme.textSecondary)
                        .maxLines(1)
                        .width('100%')
                        .margin({ top: 2 })
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  SymbolGlyph(this.pickedId === it.id
                    ? $r('sys.symbol.checkmark_circle_fill')
                    : $r('sys.symbol.circle'))
                    .fontSize(18)
                    .fontColor([this.pickedId === it.id ? this.theme.brandColor : this.theme.textSecondary])
                }
                .width('100%')
                .padding({ left: GAP_M, right: GAP_M, top: 10, bottom: 10 })
              }
            }
          }, (it: PickerItem) => it.id)
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: PAD_PAGE, right: PAD_PAGE })
        .scrollBar(BarState.Off)
      }

      Row() {
        Text(this.pickedId.length > 0 ? L10n.translate('已选 1 项') : L10n.translate('请选择目标'))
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
        Button(this.confirming ? L10n.translate('处理中…') : L10n.translate('确定'))
          .height(34)
          .fontSize(13)
          .backgroundColor(this.theme.brandColor)
          .fontColor(Color.White)
          .borderRadius(RADIUS_CHIP)
          .margin({ left: 8 })
          .enabled(this.pickedId.length > 0 && !this.confirming)
          .onClick(() => {
            tapFeedback()
            this.onConfirm(this.pickedId)
          })
      }
      .width('100%')
      .padding({ left: PAD_PAGE, right: PAD_PAGE, top: 8, bottom: 16 })
    }
    .width('100%')
    .height('72%')
    .backgroundColor(this.theme.cardBg)
    .borderRadius({ topLeft: 20, topRight: 20 })
    .shadow({ radius: 24, color: this.theme.cardShadow })
  }
}
