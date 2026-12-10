/**
 * StashSift — 收藏页数据缓存（进程内静态）
 *
 * 底栏 replaceUrl 切页会销毁重建收藏页组件，@State 数据会丢。
 * 这里把最近一次成功拉到的短片 / 演员 / 工作室留在模块级静态字段里：
 * 重建后先灌进 @State 秒开，再按「版本号 + 排序签名 + TTL」决定要不要后台刷新。
 * 只放内存，不落盘；切服务器档案 / 退出 / 改配置时调用 clear()。
 */
import { Scene, PerformerDto, StudioDto } from '../models/Models'

/** 收藏页数据缓存 */
export class FavoritesCache {
  /** 数据新鲜期：5 分钟内且版本、排序都没变就不发请求 */
  static readonly TTL_MS: number = 5 * 60 * 1000

  /* ---------------- 短片 ---------------- */
  static scenes: Scene[] = []
  static scenesLoaded: boolean = false
  static scenesVersion: number = 0
  static scenesSortKey: string = ''
  static scenesStamp: number = 0

  /* ---------------- 演员 ---------------- */
  static performers: PerformerDto[] = []
  static performersLoaded: boolean = false
  static performersVersion: number = 0
  static performersSortKey: string = ''
  static performersStamp: number = 0

  /* ---------------- 工作室 ---------------- */
  static studios: StudioDto[] = []
  static studiosLoaded: boolean = false
  static studiosVersion: number = 0
  static studiosSortKey: string = ''
  static studiosStamp: number = 0

  /** 最近一次写入任意分段的时间戳（排查用） */
  static stamp: number = 0

  static putScenes(list: Scene[], version: number, sortKey: string): void {
    FavoritesCache.scenes = list.slice()
    FavoritesCache.scenesLoaded = true
    FavoritesCache.scenesVersion = version
    FavoritesCache.scenesSortKey = sortKey
    FavoritesCache.scenesStamp = Date.now()
    FavoritesCache.stamp = FavoritesCache.scenesStamp
  }

  static putPerformers(list: PerformerDto[], version: number, sortKey: string): void {
    FavoritesCache.performers = list.slice()
    FavoritesCache.performersLoaded = true
    FavoritesCache.performersVersion = version
    FavoritesCache.performersSortKey = sortKey
    FavoritesCache.performersStamp = Date.now()
    FavoritesCache.stamp = FavoritesCache.performersStamp
  }

  static putStudios(list: StudioDto[], version: number, sortKey: string): void {
    FavoritesCache.studios = list.slice()
    FavoritesCache.studiosLoaded = true
    FavoritesCache.studiosVersion = version
    FavoritesCache.studiosSortKey = sortKey
    FavoritesCache.studiosStamp = Date.now()
    FavoritesCache.stamp = FavoritesCache.studiosStamp
  }

  static clear(): void {
    FavoritesCache.scenes = []
    FavoritesCache.scenesLoaded = false
    FavoritesCache.scenesVersion = 0
    FavoritesCache.scenesSortKey = ''
    FavoritesCache.scenesStamp = 0

    FavoritesCache.performers = []
    FavoritesCache.performersLoaded = false
    FavoritesCache.performersVersion = 0
    FavoritesCache.performersSortKey = ''
    FavoritesCache.performersStamp = 0

    FavoritesCache.studios = []
    FavoritesCache.studiosLoaded = false
    FavoritesCache.studiosVersion = 0
    FavoritesCache.studiosSortKey = ''
    FavoritesCache.studiosStamp = 0

    FavoritesCache.stamp = 0
    console.info('[FavoritesCache] clear')
  }

  /**
   * 该段是否新鲜：已成功加载过、版本与排序签名一致、且写入时间未超过 TTL。
   * kind：scenes / performers / studios
   */
  static isFresh(kind: string, version: number, sortKey: string,
    ttlMs: number = FavoritesCache.TTL_MS): boolean {
    let loaded: boolean = false
    let cachedVersion: number = 0
    let cachedSortKey: string = ''
    let cachedStamp: number = 0
    if (kind === 'scenes') {
      loaded = FavoritesCache.scenesLoaded
      cachedVersion = FavoritesCache.scenesVersion
      cachedSortKey = FavoritesCache.scenesSortKey
      cachedStamp = FavoritesCache.scenesStamp
    } else if (kind === 'performers') {
      loaded = FavoritesCache.performersLoaded
      cachedVersion = FavoritesCache.performersVersion
      cachedSortKey = FavoritesCache.performersSortKey
      cachedStamp = FavoritesCache.performersStamp
    } else if (kind === 'studios') {
      loaded = FavoritesCache.studiosLoaded
      cachedVersion = FavoritesCache.studiosVersion
      cachedSortKey = FavoritesCache.studiosSortKey
      cachedStamp = FavoritesCache.studiosStamp
    } else {
      return false
    }
    if (!loaded || cachedVersion !== version || cachedSortKey !== sortKey) {
      return false
    }
    if (cachedStamp <= 0) {
      return false
    }
    return Date.now() - cachedStamp < ttlMs
  }
}