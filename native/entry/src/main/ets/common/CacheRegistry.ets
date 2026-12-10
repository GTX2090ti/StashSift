/**
 * StashSift — 进程内缓存清理注册表
 *
 * 批次 3 给各独立页加了模块级静态缓存。切换服务器档案 / 修改服务器配置时，
 * 这些缓存必须一起作废，否则会显示上一台服务器的数据。
 *
 * 各页面的缓存类在模块加载时把自己的 clear() 注册进来；这里不反向 import 页面，
 * 避免页面 → AppSettings → 页面 的循环依赖。
 */
export class CacheRegistry {
  private static cleaners: (() => void)[] = []

  /** 注册一个清理函数（模块加载时调用一次即可） */
  static register(cleaner: () => void): void {
    CacheRegistry.cleaners.push(cleaner)
  }

  /** 统一清理所有已注册的缓存 */
  static clearAll(): void {
    for (let i = 0; i < CacheRegistry.cleaners.length; i++) {
      try {
        CacheRegistry.cleaners[i]()
      } catch (e) {
        console.error('[CacheRegistry] clear failed: ' + (e as Error).message)
      }
    }
    console.info('[CacheRegistry] clearAll count=' + CacheRegistry.cleaners.length.toString())
  }
}