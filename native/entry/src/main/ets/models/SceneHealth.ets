/**
 * StashSift — 「待整理」体检项
 *
 * filter 片段按 Stash v0.31.1 的 schema 与 pkg/sqlite 实现核对：
 * - organized：SceneFilterType.organized 是 Boolean
 * - performers：MultiCriterionInput，IS_NULL 走 LEFT JOIN performers_scenes 后判空
 * - tags：HierarchicalMultiCriterionInput，IS_NULL 同上
 * - rating100：IntCriterionInput，IS_NULL → scenes.rating100 IS NULL（0 分即未评分）
 * - file_count：IntCriterionInput，服务端按 (SELECT COUNT(*) FROM scenes_files …) 比较
 *
 * 资料库卡片的计数和短片列表的筛选都用这里的同一份片段，避免数字和列表对不上。
 */
import {
  L10N_KEY_HEALTH_NO_FILES,
  L10N_KEY_HEALTH_NO_FILES_HINT,
  L10N_KEY_HEALTH_NO_PERFORMERS,
  L10N_KEY_HEALTH_NO_PERFORMERS_HINT,
  L10N_KEY_HEALTH_NO_TAGS,
  L10N_KEY_HEALTH_NO_TAGS_HINT,
  L10N_KEY_HEALTH_UNORGANIZED,
  L10N_KEY_HEALTH_UNORGANIZED_HINT,
  L10N_KEY_HEALTH_UNRATED,
  L10N_KEY_HEALTH_UNRATED_HINT
} from '../common/L10nKeys'

export class SceneHealthDef {
  key: string = ''
  label: string = ''
  hint: string = ''
  /** scene_filter 里的一个 JSON 片段，不含外层花括号 */
  filter: string = ''

  constructor(key: string, label: string, hint: string, filter: string) {
    this.key = key
    this.label = label
    this.hint = hint
    this.filter = filter
  }
}

export const SCENE_HEALTH_DEFS: SceneHealthDef[] = [
  new SceneHealthDef('unorganized', L10N_KEY_HEALTH_UNORGANIZED, L10N_KEY_HEALTH_UNORGANIZED_HINT,
    '"organized":false'),
  new SceneHealthDef('noPerformers', L10N_KEY_HEALTH_NO_PERFORMERS, L10N_KEY_HEALTH_NO_PERFORMERS_HINT,
    '"performers":{"modifier":"IS_NULL"}'),
  new SceneHealthDef('noTags', L10N_KEY_HEALTH_NO_TAGS, L10N_KEY_HEALTH_NO_TAGS_HINT,
    '"tags":{"modifier":"IS_NULL"}'),
  new SceneHealthDef('unrated', L10N_KEY_HEALTH_UNRATED, L10N_KEY_HEALTH_UNRATED_HINT,
    '"rating100":{"value":0,"modifier":"IS_NULL"}'),
  new SceneHealthDef('noFiles', L10N_KEY_HEALTH_NO_FILES, L10N_KEY_HEALTH_NO_FILES_HINT,
    '"file_count":{"value":0,"modifier":"EQUALS"}')
]

export function sceneHealthDef(key: string): SceneHealthDef | null {
  for (let i = 0; i < SCENE_HEALTH_DEFS.length; i++) {
    if (SCENE_HEALTH_DEFS[i].key === key) {
      return SCENE_HEALTH_DEFS[i]
    }
  }
  return null
}

/** 供 findScenes 直接使用的 scene_filter JSON（带花括号） */
export function sceneHealthFilterJson(key: string): string {
  const d: SceneHealthDef | null = sceneHealthDef(key)
  return d === null ? '{}' : '{' + d.filter + '}'
}
