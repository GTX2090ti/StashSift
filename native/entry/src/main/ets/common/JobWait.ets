/**
 * StashSift — 批量任务后台等待状态机（纯逻辑，便于单测）
 *
 * 规则：
 * - 拉任务队列连续抛错达 3 次判失败（单次网络抖动不算）
 * - 队列里看到任务：FINISHED 成功；FAILED 失败；CANCELLED 归为取消；
 *   READY / RUNNING / STOPPING 继续等（Stash JobStatus 只有 READY / RUNNING / FINISHED /
 *   STOPPING / CANCELLED / FAILED；队列里的 STOPPING 是取消中的过渡态，服务端随后会转为 CANCELLED）
 * - 连续 2 轮队列里看不到任务：查 jobStatus 终态；
 *   FINISHED 成功；FAILED 失败；CANCELLED / STOPPING 归为取消（STOPPING 已被叫停，不会再转 FINISHED）；
 *   查不到 / 查询失败 / 非终态则继续等，仍不确定时返回 UNCONFIRMED（不谎报成功）
 */
import { JobDto } from '../models/Models'

export enum WaitOutcome {
  SUCCESS = 0,
  FAILED = 1,
  UNCONFIRMED = 2,
  CANCELLED = 3
}

/** 等待结果：除 outcome 外带上终态状态名，便于诊断 */
export class JobWaitResult {
  outcome: WaitOutcome = WaitOutcome.UNCONFIRMED
  /** 判定成功/失败/取消时的终态（FINISHED / FAILED / CANCELLED / STOPPING）；查询错误或未确认时为空串 */
  terminalStatus: string = ''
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
    const r: JobWaitResult = await JobWait.waitResult(
      id, fetchQueue, fetchStatus, sleep, maxRounds, pollMs, errorLimit, missThreshold, unknownLimit
    )
    return r.outcome
  }

  static async waitResult(
    id: string,
    fetchQueue: () => Promise<JobDto[]>,
    fetchStatus: (jobId: string) => Promise<string>,
    sleep: (ms: number) => Promise<void>,
    maxRounds: number = JOB_MAX_ROUNDS,
    pollMs: number = JOB_POLL_MS,
    errorLimit: number = JOB_ERROR_LIMIT,
    missThreshold: number = JOB_MISS_THRESHOLD,
    unknownLimit: number = JOB_UNKNOWN_LIMIT
  ): Promise<JobWaitResult> {
    const out: JobWaitResult = new JobWaitResult()
    if (id.length === 0) {
      out.outcome = WaitOutcome.SUCCESS
      return out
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
          out.outcome = WaitOutcome.FAILED
          return out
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
          out.outcome = WaitOutcome.SUCCESS
          out.terminalStatus = st
          return out
        }
        if (st === 'FAILED' || st === 'CANCELLED') {
          // 队列里的 STOPPING 是过渡态：继续等它转为 CANCELLED
          out.outcome = JobWait.outcomeForTerminalStatus(st)
          out.terminalStatus = st
          return out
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
          out.outcome = WaitOutcome.SUCCESS
          out.terminalStatus = terminal
          return out
        }
        if (JobWait.isTerminalFailure(terminal)) {
          out.outcome = JobWait.outcomeForTerminalStatus(terminal)
          out.terminalStatus = terminal
          return out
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
        out.outcome = WaitOutcome.UNCONFIRMED
        return out
      }
    }
    out.outcome = WaitOutcome.UNCONFIRMED
    return out
  }

  /** jobStatus 终态：FAILED / CANCELLED / STOPPING（STOPPING 已被叫停，不会再转 FINISHED） */
  private static isTerminalFailure(status: string): boolean {
    return status === 'FAILED' || status === 'CANCELLED' || status === 'STOPPING'
  }

  /** 终态映射：CANCELLED / STOPPING 属于取消，与真正的 FAILED 分开 */
  private static outcomeForTerminalStatus(status: string): WaitOutcome {
    if (status === 'CANCELLED' || status === 'STOPPING') {
      return WaitOutcome.CANCELLED
    }
    return WaitOutcome.FAILED
  }
}
