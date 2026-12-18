/**
 * StashSift — 任务状态标签（纯逻辑，便于单测）
 *
 * 返回 L10n 的中文源串，由调用方翻译；未知状态返回空串，
 * 调用方按服务端原文显示（不把服务端字符串丢进翻译表，避免误译）。
 */
import {
  L10N_KEY_TASK_STATUS_CANCELLED,
  L10N_KEY_TASK_STATUS_FAILED,
  L10N_KEY_TASK_STATUS_FINISHED,
  L10N_KEY_TASK_STATUS_READY,
  L10N_KEY_TASK_STATUS_RUNNING,
  L10N_KEY_TASK_STATUS_STOPPING
} from './L10nKeys'

export class TaskStatus {
  static labelSource(status: string): string {
    if (status === 'FINISHED') {
      return L10N_KEY_TASK_STATUS_FINISHED
    }
    if (status === 'RUNNING') {
      return L10N_KEY_TASK_STATUS_RUNNING
    }
    if (status === 'FAILED') {
      return L10N_KEY_TASK_STATUS_FAILED
    }
    if (status === 'CANCELLED') {
      return L10N_KEY_TASK_STATUS_CANCELLED
    }
    if (status === 'STOPPING') {
      return L10N_KEY_TASK_STATUS_STOPPING
    }
    if (status === 'READY') {
      return L10N_KEY_TASK_STATUS_READY
    }
    return ''
  }
}
