/**
 * StashSift — 动态 L10n key 集中常量（纯字符串字面量，不 import 任何模块，避免循环依赖）
 *
 * 命名约定（护栏依赖，务必遵守）：
 * - 本文件只放「用户可见文案」常量，且名字必须以 L10N_KEY_ 开头；
 * - tools/gen-l10n-used-keys.py 只把 export const 中名字以 L10N_KEY_ 开头的字符串当作文案 key
 *   收进 L10nUsedKeys.ets，并要求 EN / JA 两表都有对应条目；普通业务常量不会被收集；
 * - 颜色、缓存键、业务配置等普通业务常量不要使用 L10N_KEY_ 前缀，也不要放这里，
 *   否则会被误当作界面文案而污染 EN / JA 一致性断言。
 *
 * 这些 key 不是直接写在 translate 的单引号字面量里，而是来自数组、映射表或函数返回值：
 * 统一收在这里，动态调用点改为引用常量。L10n.test.ets 校验每个常量在 EN / JA 表里都有条目。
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

/** 列表排序标签（SortOption.label，显示处统一 L10n.translate(option.label)） */
export const L10N_KEY_SORT_NAME: string = '名称'
export const L10N_KEY_SORT_DATE_ADDED: string = '添加时间'
export const L10N_KEY_SORT_SCENE_COUNT: string = '短片数'
export const L10N_KEY_SORT_RATING: string = '评分'
export const L10N_KEY_SORT_DATE: string = '日期'
export const L10N_KEY_SORT_FAVORITE_TIME: string = '收藏时间'
export const L10N_KEY_SORT_LATEST: string = '最新'
export const L10N_KEY_SORT_TITLE: string = '标题'
export const L10N_KEY_SORT_DURATION: string = '时长'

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
