/**
 * StashSift — 列表页排序选项（与短片列表同一套交互：芯片 + bindMenu）
 *
 * label 存中文源文案（L10N_KEY_* 常量），显示处统一走 L10n.translate(label)，
 * 这样切换语言时按当前语言实时翻译，不受模块顶层只执行一次的限制。
 */
import { GlassTheme } from './GlassUtils'
import { L10n } from '../settings/L10n'
import {
  L10N_KEY_SORT_NAME,
  L10N_KEY_SORT_DATE_ADDED,
  L10N_KEY_SORT_SCENE_COUNT,
  L10N_KEY_SORT_RATING,
  L10N_KEY_SORT_DATE,
  L10N_KEY_SORT_FAVORITE_TIME,
  L10N_KEY_SORT_LATEST,
  L10N_KEY_SORT_TITLE,
  L10N_KEY_SORT_DURATION
} from './L10nKeys'

export class SortOption {
  label: string = ''
  sort: string = ''
  dir: string = ''

  constructor(label: string, sort: string, dir: string) {
    this.label = label
    this.sort = sort
    this.dir = dir
  }
}

/** 工作室 */
export const STUDIO_SORTS: SortOption[] = [
  new SortOption(L10N_KEY_SORT_NAME, 'name', 'ASC'),
  new SortOption(L10N_KEY_SORT_DATE_ADDED, 'created_at', 'DESC'),
  new SortOption(L10N_KEY_SORT_SCENE_COUNT, 'scenes_count', 'DESC'),
  new SortOption(L10N_KEY_SORT_RATING, 'rating', 'DESC')
]

/** 标签 */
export const TAG_SORTS: SortOption[] = [
  new SortOption(L10N_KEY_SORT_NAME, 'name', 'ASC'),
  new SortOption(L10N_KEY_SORT_DATE_ADDED, 'created_at', 'DESC'),
  new SortOption(L10N_KEY_SORT_SCENE_COUNT, 'scenes_count', 'DESC')
]

/** 集合 */
export const GROUP_SORTS: SortOption[] = [
  new SortOption(L10N_KEY_SORT_NAME, 'name', 'ASC'),
  new SortOption(L10N_KEY_SORT_DATE, 'date', 'DESC'),
  new SortOption(L10N_KEY_SORT_DATE_ADDED, 'created_at', 'DESC')
]

/** 演员 */
export const PERFORMER_SORTS: SortOption[] = [
  new SortOption(L10N_KEY_SORT_NAME, 'name', 'ASC'),
  new SortOption(L10N_KEY_SORT_DATE_ADDED, 'created_at', 'DESC'),
  new SortOption(L10N_KEY_SORT_SCENE_COUNT, 'scenes_count', 'DESC'),
  new SortOption(L10N_KEY_SORT_RATING, 'rating', 'DESC')
]

/** 收藏短片 */
export const SCENE_FAV_SORTS: SortOption[] = [
  new SortOption(L10N_KEY_SORT_FAVORITE_TIME, 'favorite_at', 'DESC'),
  new SortOption(L10N_KEY_SORT_LATEST, 'date', 'DESC'),
  new SortOption(L10N_KEY_SORT_RATING, 'rating', 'DESC'),
  new SortOption(L10N_KEY_SORT_TITLE, 'title', 'ASC'),
  new SortOption(L10N_KEY_SORT_DURATION, 'duration', 'DESC')
]

/** 生成排序菜单（菜单项同样按当前语言翻译 label） */
export function buildSortMenu(
  opts: SortOption[], current: number, theme: GlassTheme,
  onPick: (idx: number) => void): MenuElement[] {
  const items: MenuElement[] = []
  for (let i = 0; i < opts.length; i++) {
    const idx: number = i
    items.push({
      value: L10n.translate(opts[i].label),
      action: () => {
        onPick(idx)
      }
    })
  }
  return items
}
