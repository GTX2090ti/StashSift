/**
 * StashSift — 五个列表页数据缓存（进程内静态）
 *
 * 底栏 replaceUrl 切页会销毁重建列表页组件，@State 数据会丢。
 * 这里把最近一次成功拉到的短片 / 演员 / 工作室 / 标签 / 集合留在模块级静态字段里：
 * 重建后先灌进 @State 秒开，再按「版本号 + 排序签名 + TTL」决定要不要后台刷新。
 * 只放内存，不落盘；切服务器档案 / 退出 / 改配置时调用 clear()。
 */
import { Scene, Performer, Studio, Tag, GroupDto } from '../models/Models'

/** 列表页数据缓存 */
export class ListCache {
  /** 数据新鲜期：5 分钟内且版本、排序都没变就不发请求 */
  static readonly TTL_MS: number = 5 * 60 * 1000

  /* ---------------- 短片 ---------------- */
  static scenes: Scene[] = []
  static scenesLoaded: boolean = false
  static scenesVersion: number = 0
  static scenesSortKey: string = ''
  static scenesStamp: number = 0

  /* ---------------- 演员 ---------------- */
  static performers: Performer[] = []
  static performersLoaded: boolean = false
  static performersVersion: number = 0
  static performersSortKey: string = ''
  static performersStamp: number = 0

  /* ---------------- 工作室 ---------------- */
  static studios: Studio[] = []
  static studiosLoaded: boolean = false
  static studiosVersion: number = 0
  static studiosSortKey: string = ''
  static studiosStamp: number = 0

  /* ---------------- 标签 ---------------- */
  static tags: Tag[] = []
  static tagsLoaded: boolean = false
  static tagsVersion: number = 0
  static tagsSortKey: string = ''
  static tagsStamp: number = 0

  /* ---------------- 集合 ---------------- */
  static groups: GroupDto[] = []
  static groupsLoaded: boolean = false
  static groupsVersion: number = 0
  static groupsSortKey: string = ''
  static groupsStamp: number = 0

  /** 最近一次写入任意分段的时间戳（排查用） */
  static stamp: number = 0

  static putScenes(list: Scene[], version: number, sortKey: string): void {
    ListCache.scenes = list.slice()
    ListCache.scenesLoaded = true
    ListCache.scenesVersion = version
    ListCache.scenesSortKey = sortKey
    ListCache.scenesStamp = Date.now()
    ListCache.stamp = ListCache.scenesStamp
  }

  static putPerformers(list: Performer[], version: number, sortKey: string): void {
    ListCache.performers = list.slice()
    ListCache.performersLoaded = true
    ListCache.performersVersion = version
    ListCache.performersSortKey = sortKey
    ListCache.performersStamp = Date.now()
    ListCache.stamp = ListCache.performersStamp
  }

  static putStudios(list: Studio[], version: number, sortKey: string): void {
    ListCache.studios = list.slice()
    ListCache.studiosLoaded = true
    ListCache.studiosVersion = version
    ListCache.studiosSortKey = sortKey
    ListCache.studiosStamp = Date.now()
    ListCache.stamp = ListCache.studiosStamp
  }

  static putTags(list: Tag[], version: number, sortKey: string): void {
    ListCache.tags = list.slice()
    ListCache.tagsLoaded = true
    ListCache.tagsVersion = version
    ListCache.tagsSortKey = sortKey
    ListCache.tagsStamp = Date.now()
    ListCache.stamp = ListCache.tagsStamp
  }

  static putGroups(list: GroupDto[], version: number, sortKey: string): void {
    ListCache.groups = list.slice()
    ListCache.groupsLoaded = true
    ListCache.groupsVersion = version
    ListCache.groupsSortKey = sortKey
    ListCache.groupsStamp = Date.now()
    ListCache.stamp = ListCache.groupsStamp
  }

  static clear(): void {
    ListCache.scenes = []
    ListCache.scenesLoaded = false
    ListCache.scenesVersion = 0
    ListCache.scenesSortKey = ''
    ListCache.scenesStamp = 0

    ListCache.performers = []
    ListCache.performersLoaded = false
    ListCache.performersVersion = 0
    ListCache.performersSortKey = ''
    ListCache.performersStamp = 0

    ListCache.studios = []
    ListCache.studiosLoaded = false
    ListCache.studiosVersion = 0
    ListCache.studiosSortKey = ''
    ListCache.studiosStamp = 0

    ListCache.tags = []
    ListCache.tagsLoaded = false
    ListCache.tagsVersion = 0
    ListCache.tagsSortKey = ''
    ListCache.tagsStamp = 0

    ListCache.groups = []
    ListCache.groupsLoaded = false
    ListCache.groupsVersion = 0
    ListCache.groupsSortKey = ''
    ListCache.groupsStamp = 0

    ListCache.stamp = 0
    console.info('[ListCache] clear')
  }

  /**
   * 该段是否新鲜：已成功加载过、版本与排序签名一致、且写入时间未超过 TTL。
   * kind：scenes / performers / studios / tags / groups
   */
  static isFresh(kind: string, version: number, sortKey: string,
    ttlMs: number = ListCache.TTL_MS): boolean {
    let loaded: boolean = false
    let cachedVersion: number = 0
    let cachedSortKey: string = ''
    let cachedStamp: number = 0
    if (kind === 'scenes') {
      loaded = ListCache.scenesLoaded
      cachedVersion = ListCache.scenesVersion
      cachedSortKey = ListCache.scenesSortKey
      cachedStamp = ListCache.scenesStamp
    } else if (kind === 'performers') {
      loaded = ListCache.performersLoaded
      cachedVersion = ListCache.performersVersion
      cachedSortKey = ListCache.performersSortKey
      cachedStamp = ListCache.performersStamp
    } else if (kind === 'studios') {
      loaded = ListCache.studiosLoaded
      cachedVersion = ListCache.studiosVersion
      cachedSortKey = ListCache.studiosSortKey
      cachedStamp = ListCache.studiosStamp
    } else if (kind === 'tags') {
      loaded = ListCache.tagsLoaded
      cachedVersion = ListCache.tagsVersion
      cachedSortKey = ListCache.tagsSortKey
      cachedStamp = ListCache.tagsStamp
    } else if (kind === 'groups') {
      loaded = ListCache.groupsLoaded
      cachedVersion = ListCache.groupsVersion
      cachedSortKey = ListCache.groupsSortKey
      cachedStamp = ListCache.groupsStamp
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
