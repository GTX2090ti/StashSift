/**
 * StashSift — 批量任务后台等待状态机（纯逻辑，便于单测）
 *
 * 规则：
 * - 拉任务队列连续抛错达 3 次判失败（单次网络抖动不算）
 * - 队列里看到任务：FINISHED 成功；FAILED / CANCELLED / STOPPED 失败；其余继续等
 * - 连续 2 轮队列里看不到任务：查 jobStatus 终态；
 *   FINISHED 成功；FAILED / CANCELLED / STOPPED 失败；
 *   查不到 / 查询失败 / 非终态则继续等，仍不确定时返回 UNCONFIRMED（不谎报成功）
 */
import { JobDto } from '../models/Models'

export enum WaitOutcome {
  SUCCESS = 0,
  FAILED = 1,
  UNCONFIRMED = 2
}

export const JOB_POLL_MS: number = 800
export const JOB_MAX_ROUNDS: number = 45
export const JOB_ERROR_LIMIT: number = 3
export const JOB_MISS_THRESHOLD: number = 2
export const JOB_UNKNOWN_LIMIT: number = 3

export class JobWait {
  static async wait(
    id: string,
    fetchQueue: () => Promise<JobDto[]>,
    fetchStatus: (jobId: string) => Promise<string>,
    sleep: (ms: number) => Promise<void>,
    maxRounds: number = JOB_MAX_ROUNDS,
    pollMs: number = JOB_POLL_MS,
    errorLimit: number = JOB_ERROR_LIMIT,
    missThreshold: number = JOB_MISS_THRESHOLD,
    unknownLimit: number = JOB_UNKNOWN_LIMIT
  ): Promise<WaitOutcome> {
    if (id.length === 0) {
      return WaitOutcome.SUCCESS
    }
    let misses: number = 0
    let errors: number = 0
    let unknownStatusChecks: number = 0
    for (let i = 0; i < maxRounds; i++) {
      await sleep(pollMs)
      let jobs: JobDto[] = []
      try {
        const raw: JobDto[] | null | undefined = await fetchQueue()
        jobs = raw === undefined || raw === null ? [] : raw
        errors = 0
      } catch (e) {
        errors = errors + 1
        if (errors >= errorLimit) {
          return WaitOutcome.FAILED
        }
        continue
      }

      let found: boolean = false
      for (let k = 0; k < jobs.length; k++) {
        const j: JobDto = jobs[k]
        const jid: string = j.id === undefined || j.id === null ? '' : j.id
        if (jid !== id) {
          continue
        }
        found = true
        const st: string = j.status === undefined || j.status === null ? '' : j.status
        if (st === 'FINISHED') {
          return WaitOutcome.SUCCESS
        }
        if (st === 'FAILED' || st === 'CANCELLED' || st === 'STOPPED') {
          return WaitOutcome.FAILED
        }
      }

      if (found) {
        misses = 0
        unknownStatusChecks = 0
        continue
      }

      misses = misses + 1
      if (misses < missThreshold) {
        continue
      }
      // 任务从队列消失：查终态再下结论，不能直接当成功
      let terminal: string = ''
      let statusFailed: boolean = false
      try {
        terminal = await fetchStatus(id)
      } catch (e2) {
        statusFailed = true
      }
      if (!statusFailed) {
        if (terminal === 'FINISHED') {
          return WaitOutcome.SUCCESS
        }
        if (terminal === 'FAILED' || terminal === 'CANCELLED' || terminal === 'STOPPED') {
          return WaitOutcome.FAILED
        }
        if (terminal === 'READY' || terminal === 'RUNNING') {
          // 明确还在跑：继续等，不算「不确定」
          unknownStatusChecks = 0
          continue
        }
      }
      // 查不到（空串）或查询抛错：再等几轮
      unknownStatusChecks = unknownStatusChecks + 1
      if (unknownStatusChecks >= unknownLimit) {
        return WaitOutcome.UNCONFIRMED
      }
    }
    return WaitOutcome.UNCONFIRMED
  }
}
