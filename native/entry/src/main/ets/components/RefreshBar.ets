/**
 * StashSift — 顶部细进度条（后台静默刷新指示）
 *
 * 详情页写操作 / 返回 / 刷新时不再整页 Loading：
 * 旧内容留在屏幕上，导航栏下方只显示这一条 2vp 线性进度条。
 */
@Component
export struct RefreshBar {
  /** 是否显示 */
  @Prop visible: boolean = false
  /** 进度条颜色（通常传页面主题色） */
  @Prop color: ResourceColor = '#FF0A59F7'

  build() {
    if (this.visible) {
      Progress({ value: 35, total: 100, type: ProgressType.Linear })
        .width('100%')
        .height(2)
        .color(this.color)
        .backgroundColor('#00000000')
    }
  }
}
