/**
 * StashSift — 动态 L10n key 集中常量（纯字符串字面量，不 import 任何模块，避免循环依赖）
 *
 * 这些 key 不是直接写在 translate 的单引号字面量里，而是来自数组、映射表或函数返回值：
 * 统一收在这里，动态调用点改为引用常量。tools/gen-l10n-used-keys.py 同时扫描本文件的常量值
 * 与 src/main 里 translate 的字面量；L10n.test.ets 校验这里的每个常量在 EN / JA 表里都有条目。
 */
/** 来源未知提示（ScraperIndex 返回，ScraperStorePage 动态翻译） */
export const L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT: string = '来源未知，无法判断更新'

/** GraphQL 固定错误文案（GraphQlErrors / StashApi 动态翻译） */
export const L10N_KEY_GRAPHQL_ERROR_FALLBACK: string = '服务端返回错误'
export const L10N_KEY_GRAPHQL_PARSE_ERROR: string = '服务端响应无法解析'

/** 任务状态标签（TaskStatus 返回，StashTasksPage 动态翻译） */
export const L10N_KEY_TASK_STATUS_FINISHED: string = '已完成'
export const L10N_KEY_TASK_STATUS_RUNNING: string = '进行中'
export const L10N_KEY_TASK_STATUS_FAILED: string = '失败'
export const L10N_KEY_TASK_STATUS_CANCELLED: string = '已取消'
export const L10N_KEY_TASK_STATUS_STOPPING: string = '停止中'
export const L10N_KEY_TASK_STATUS_READY: string = '排队中'

/** 底部导航标签（GlassDock titles 数组） */
export const L10N_KEY_TAB_HOME: string = '主页'
export const L10N_KEY_TAB_SCENES: string = '短片'
export const L10N_KEY_TAB_FAVORITES: string = '收藏'
export const L10N_KEY_TAB_LIBRARY: string = '资料库'
export const L10N_KEY_TAB_SETTINGS: string = '设置'

/** 资料库入口（LibraryPage entries 数组） */
export const L10N_KEY_LIBRARY_PERFORMERS: string = '演员'
export const L10N_KEY_LIBRARY_STUDIOS: string = '工作室'
export const L10N_KEY_LIBRARY_TAGS: string = '标签'
export const L10N_KEY_LIBRARY_GROUPS: string = '集合'
export const L10N_KEY_LIBRARY_DEDUPE: string = '去重'

/** 待整理体检项（SceneHealth SCENE_HEALTH_DEFS 的 label / hint） */
export const L10N_KEY_HEALTH_UNORGANIZED: string = '未整理'
export const L10N_KEY_HEALTH_UNORGANIZED_HINT: string = '还没标记为已整理'
export const L10N_KEY_HEALTH_NO_PERFORMERS: string = '无演员'
export const L10N_KEY_HEALTH_NO_PERFORMERS_HINT: string = '一个演员都没有'
export const L10N_KEY_HEALTH_NO_TAGS: string = '无标签'
export const L10N_KEY_HEALTH_NO_TAGS_HINT: string = '一个标签都没有'
export const L10N_KEY_HEALTH_UNRATED: string = '0 分'
export const L10N_KEY_HEALTH_UNRATED_HINT: string = '没有评分（未评分）'
export const L10N_KEY_HEALTH_NO_FILES: string = '缺文件'
export const L10N_KEY_HEALTH_NO_FILES_HINT: string = '没有文件记录'

/** 全部动态 key 常量（新增常量时同步加到这里；L10n.test.ets 逐条校验 EN / JA 覆盖） */
export const L10N_KEY_CONSTANTS: string[] = [
  L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT,
  L10N_KEY_GRAPHQL_ERROR_FALLBACK,
  L10N_KEY_GRAPHQL_PARSE_ERROR,
  L10N_KEY_TASK_STATUS_FINISHED,
  L10N_KEY_TASK_STATUS_RUNNING,
  L10N_KEY_TASK_STATUS_FAILED,
  L10N_KEY_TASK_STATUS_CANCELLED,
  L10N_KEY_TASK_STATUS_STOPPING,
  L10N_KEY_TASK_STATUS_READY,
  L10N_KEY_TAB_HOME,
  L10N_KEY_TAB_SCENES,
  L10N_KEY_TAB_FAVORITES,
  L10N_KEY_TAB_LIBRARY,
  L10N_KEY_TAB_SETTINGS,
  L10N_KEY_LIBRARY_PERFORMERS,
  L10N_KEY_LIBRARY_STUDIOS,
  L10N_KEY_LIBRARY_TAGS,
  L10N_KEY_LIBRARY_GROUPS,
  L10N_KEY_LIBRARY_DEDUPE,
  L10N_KEY_HEALTH_UNORGANIZED,
  L10N_KEY_HEALTH_UNORGANIZED_HINT,
  L10N_KEY_HEALTH_NO_PERFORMERS,
  L10N_KEY_HEALTH_NO_PERFORMERS_HINT,
  L10N_KEY_HEALTH_NO_TAGS,
  L10N_KEY_HEALTH_NO_TAGS_HINT,
  L10N_KEY_HEALTH_UNRATED,
  L10N_KEY_HEALTH_UNRATED_HINT,
  L10N_KEY_HEALTH_NO_FILES,
  L10N_KEY_HEALTH_NO_FILES_HINT,
]
