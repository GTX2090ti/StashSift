/**
 * StashSift — 任务队列页轮询策略与空态判定（纯函数，便于单测）
 */

/** 轮询间隔阶梯（毫秒），下标 = 连续失败次数：正常 3s；连续失败 1 次 6s、2 次 12s、3 次及以上 30s 封顶 */
export const POLL_BACKOFF_MS: number[] = [3000, 6000, 12000, 30000]
/** 连续失败达到该次数才提示「加载失败」，单次抖动只记日志 */
export const FAIL_THRESHOLD: number = 3

export enum TasksViewState {
  /** 首屏加载中（无旧数据） */
  LOADING = 0,
  /** 尚未成功加载过（或首屏失败重试中）：不能显示「空闲」 */
  RETRYING = 1,
  /** 加载失败达阈值且无数据可显示 */
  ERROR = 2,
  /** 成功加载且队列为空 */
  IDLE = 3,
  /** 有任务数据（失败时顶部提示） */
  LIST = 4
}

/** 第 failStreak 次连续失败后的轮询间隔 */
export function pollBackoffMs(failStreak: number): number {
  const i: number = failStreak < 0 ? 0 : Math.min(failStreak, POLL_BACKOFF_MS.length - 1)
  return POLL_BACKOFF_MS[i]
}

/** 连续失败是否达到显示错误提示的阈值 */
export function shouldShowError(failStreak: number): boolean {
  return failStreak >= FAIL_THRESHOLD
}

/**
 * 任务页空态判定：
 * - loading → 整页加载
 * - 有任务数据 → 列表
 * - 空列表 + 有错误文案 → 错误页
 * - 空列表 + 曾成功加载过 → 空闲
 * - 空列表 + 尚未成功加载过（前两次失败）→ 正在重试…
 */
export function resolveTasksViewState(
  loading: boolean,
  loadedOnce: boolean,
  jobsCount: number,
  errorText: string
): TasksViewState {
  if (loading) {
    return TasksViewState.LOADING
  }
  if (jobsCount > 0) {
    return TasksViewState.LIST
  }
  if (errorText.length > 0) {
    return TasksViewState.ERROR
  }
  if (loadedOnce) {
    return TasksViewState.IDLE
  }
  return TasksViewState.RETRYING
}
