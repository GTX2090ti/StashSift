/**
 * StashSift — 列表滚动位置记忆
 *
 * 页面被 pushUrl 详情页覆盖时本身不会被销毁，返回后位置自然保留；
 * 但底部导航用 replaceUrl 切页时会销毁重建，所以这里把位置暂存在
 * AppStorage 里（仅本次进程有效），重建后尽量滚回去。
 */
export class ScrollMemory {
  private static keyOf(page: string): string {
    return 'scrollY_' + page
  }

  static save(page: string, offset: number): void {
    try {
      AppStorage.setOrCreate(ScrollMemory.keyOf(page), offset)
    } catch (e) {
      console.error('[ScrollMemory] save failed')
    }
  }

  static load(page: string): number {
    const v: number | undefined = AppStorage.get<number>(ScrollMemory.keyOf(page))
    return v === undefined ? 0 : v
  }

  /**
   * 数据异步加载后才能滚到目标位置，所以隔一段时间重试几次；
   * 如果当前已经在目标附近（从详情返回），不打断用户。
   */
  static restore(scroller: Scroller, page: string): void {
    const target: number = ScrollMemory.load(page)
    if (target <= 1) {
      return
    }
    const attempt = (left: number): void => {
      if (left <= 0) {
        return
      }
      const cur: number = scroller.currentOffset().yOffset
      if (Math.abs(cur - target) <= 2) {
        return
      }
      // 用户已经开始滚动（或页面已自动回到别的有效位置）：不要抢滚动权
      if (cur > 4) {
        return
      }
      try {
        scroller.scrollTo({ xOffset: 0, yOffset: target, animation: false })
      } catch (e) {
        console.error('[ScrollMemory] scrollTo failed')
      }
      setTimeout(() => {
        attempt(left - 1)
      }, 180)
    }
    setTimeout(() => {
      attempt(6)
    }, 80)
  }
}