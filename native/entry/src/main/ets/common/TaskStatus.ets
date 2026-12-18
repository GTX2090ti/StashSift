/**
 * StashSift — 任务状态标签（纯逻辑，便于单测）
 *
 * 返回 L10n 的中文源串，由调用方翻译；未知状态返回空串，
 * 调用方按服务端原文显示（不把服务端字符串丢进翻译表，避免误译）。
 */
export class TaskStatus {
  static labelSource(status: string): string {
    if (status === 'FINISHED') {
      return '已完成'
    }
    if (status === 'RUNNING') {
      return '进行中'
    }
    if (status === 'FAILED') {
      return '失败'
    }
    if (status === 'CANCELLED') {
      return '已取消'
    }
    if (status === 'STOPPING') {
      return '停止中'
    }
    if (status === 'READY') {
      return '排队中'
    }
    return ''
  }
}
