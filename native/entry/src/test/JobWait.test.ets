import { describe, it, expect } from '@ohos/hypium';
import { JobDto } from '../main/ets/models/Models';
import {
  JobWait,
  JobWaitResult,
  WaitOutcome,
  JOB_POLL_MS,
  JOB_MAX_ROUNDS,
  JOB_ERROR_LIMIT,
  JOB_MISS_THRESHOLD
} from '../main/ets/common/JobWait';

function job(id: string, status: string): JobDto {
  const j: JobDto = { id: id, status: status };
  return j;
}

function noSleep(ms: number): Promise<void> {
  return Promise.resolve();
}

export default function jobWaitTest() {
  describe('JobWait', () => {
    it('empty_id_is_success_without_polling', 0, async () => {
      let calls: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        calls = calls + 1;
        return [];
      };
      const status = async (id: string): Promise<string> => {
        calls = calls + 1;
        return '';
      };
      const r: WaitOutcome = await JobWait.wait('', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.SUCCESS);
      expect(calls).assertEqual(0);
    });

    it('queue_finished_success', 0, async () => {
      const queue = async (): Promise<JobDto[]> => [job('7', 'FINISHED')];
      const status = async (id: string): Promise<string> => '';
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.SUCCESS);
    });

    it('queue_failed_is_failed_and_cancelled_is_cancelled', 0, async () => {
      // 队列里的 STOPPING 是过渡态，继续等；FAILED 判失败，CANCELLED 归为取消结果
      const status = async (id: string): Promise<string> => '';
      const failedQueue = async (): Promise<JobDto[]> => [job('7', 'FAILED')];
      const fr: WaitOutcome = await JobWait.wait('7', failedQueue, status, noSleep);
      expect(fr).assertEqual(WaitOutcome.FAILED);

      const cancelledQueue = async (): Promise<JobDto[]> => [job('7', 'CANCELLED')];
      const cr: WaitOutcome = await JobWait.wait('7', cancelledQueue, status, noSleep);
      expect(cr).assertEqual(WaitOutcome.CANCELLED);
    });

    it('queue_stopping_keeps_waiting_then_cancelled', 0, async () => {
      // 队列里看到 STOPPING 不立刻判失败：服务端随后会把它转为 CANCELLED，最终走取消结果
      let round: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        round = round + 1;
        return [job('7', round === 1 ? 'STOPPING' : 'CANCELLED')];
      };
      const status = async (id: string): Promise<string> => '';
      const r: JobWaitResult = await JobWait.waitResult('7', queue, status, noSleep);
      expect(r.outcome).assertEqual(WaitOutcome.CANCELLED);
      expect(r.terminalStatus).assertEqual('CANCELLED');
      expect(round).assertEqual(2);
    });

    it('queue_running_then_finished', 0, async () => {
      let round: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        round = round + 1;
        return [job('7', round < 3 ? 'RUNNING' : 'FINISHED')];
      };
      const status = async (id: string): Promise<string> => '';
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.SUCCESS);
      expect(round).assertEqual(3);
    });

    it('three_strikes_error_tolerance_resets_after_success', 0, async () => {
      // 连续抛错 2 次后第 3 轮成功：不判失败，errors 清零
      let round: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        round = round + 1;
        if (round <= 2) {
          throw new Error('network');
        }
        return [job('7', 'FINISHED')];
      };
      const status = async (id: string): Promise<string> => '';
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.SUCCESS);
      expect(round).assertEqual(3);
    });

    it('three_consecutive_errors_failure', 0, async () => {
      let calls: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        calls = calls + 1;
        throw new Error('network down');
      };
      const status = async (id: string): Promise<string> => '';
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.FAILED);
      expect(calls).assertEqual(JOB_ERROR_LIMIT);
      expect(JOB_ERROR_LIMIT).assertEqual(3);
    });

    it('miss_threshold_queries_status_finished', 0, async () => {
      let queueCalls: number = 0;
      let statusCalls: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        queueCalls = queueCalls + 1;
        return [];
      };
      const status = async (id: string): Promise<string> => {
        statusCalls = statusCalls + 1;
        return 'FINISHED';
      };
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.SUCCESS);
      expect(queueCalls).assertEqual(JOB_MISS_THRESHOLD);
      expect(statusCalls).assertEqual(1);
      expect(JOB_MISS_THRESHOLD).assertEqual(2);
    });

    it('miss_status_terminal_failure_states', 0, async () => {
      // jobStatus 终态：FAILED 判失败；CANCELLED / STOPPING 归为取消结果（与服务端真实枚举一致）
      const queue = async (): Promise<JobDto[]> => [];
      const failedStatus = async (id: string): Promise<string> => 'FAILED';
      const fr: WaitOutcome = await JobWait.wait('7', queue, failedStatus, noSleep);
      expect(fr).assertEqual(WaitOutcome.FAILED);

      const cancelStates: string[] = ['CANCELLED', 'STOPPING'];
      for (let i = 0; i < cancelStates.length; i++) {
        const st: string = cancelStates[i];
        const statusFn = async (id: string): Promise<string> => st;
        const r: WaitOutcome = await JobWait.wait('7', queue, statusFn, noSleep);
        expect(r).assertEqual(WaitOutcome.CANCELLED);
      }
    });

    it('status_stopping_is_cancelled_outcome_with_status', 0, async () => {
      // jobStatus 直接返回 STOPPING：任务已被叫停，不会再转 FINISHED，结果归为取消并带出终态
      const emptyQueue = async (): Promise<JobDto[]> => [];
      const stoppingStatus = async (id: string): Promise<string> => 'STOPPING';
      const sr: JobWaitResult = await JobWait.waitResult('7', emptyQueue, stoppingStatus, noSleep);
      expect(sr.outcome).assertEqual(WaitOutcome.CANCELLED);
      expect(sr.terminalStatus).assertEqual('STOPPING');
    });

    it('terminal_states_detail_and_unconfirmed_branch', 0, async () => {
      // FINISHED / CANCELLED / FAILED / STOPPING 四种终态都能带出终态名并映射到正确结果
      const queueFinished = async (): Promise<JobDto[]> => [job('7', 'FINISHED')];
      const statusNone = async (id: string): Promise<string> => '';
      const fr: JobWaitResult = await JobWait.waitResult('7', queueFinished, statusNone, noSleep);
      expect(fr.outcome).assertEqual(WaitOutcome.SUCCESS);
      expect(fr.terminalStatus).assertEqual('FINISHED');

      const statusStates: string[] = ['CANCELLED', 'FAILED', 'STOPPING'];
      const expected: WaitOutcome[] = [WaitOutcome.CANCELLED, WaitOutcome.FAILED, WaitOutcome.CANCELLED];
      for (let i = 0; i < statusStates.length; i++) {
        const st: string = statusStates[i];
        const emptyQueue = async (): Promise<JobDto[]> => [];
        const status = async (id: string): Promise<string> => st;
        const r: JobWaitResult = await JobWait.waitResult('7', emptyQueue, status, noSleep);
        expect(r.outcome).assertEqual(expected[i]);
        expect(r.terminalStatus).assertEqual(st);
      }

      // 非终态 / 查不到 / 查询失败 → UNCONFIRMED，terminalStatus 为空
      const unknownQueue = async (): Promise<JobDto[]> => [];
      const unknownStatus = async (id: string): Promise<string> => 'UNKNOWN';
      const ur: JobWaitResult = await JobWait.waitResult('7', unknownQueue, unknownStatus, noSleep);
      expect(ur.outcome).assertEqual(WaitOutcome.UNCONFIRMED);
      expect(ur.terminalStatus).assertEqual('');
    });

    it('miss_status_unknown_after_retries_is_unconfirmed_not_success', 0, async () => {
      let statusCalls: number = 0;
      const queue = async (): Promise<JobDto[]> => [];
      const status = async (id: string): Promise<string> => {
        statusCalls = statusCalls + 1;
        return '';
      };
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.UNCONFIRMED);
      expect(statusCalls).assertEqual(3);
    });

    it('miss_status_throws_is_unconfirmed_not_success', 0, async () => {
      const queue = async (): Promise<JobDto[]> => [];
      const status = async (id: string): Promise<string> => {
        throw new Error('status failed');
      };
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.UNCONFIRMED);
    });

    it('miss_status_running_keeps_waiting_until_max_rounds', 0, async () => {
      let statusCalls: number = 0;
      const queue = async (): Promise<JobDto[]> => [];
      const status = async (id: string): Promise<string> => {
        statusCalls = statusCalls + 1;
        return 'RUNNING';
      };
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep, 5);
      expect(r).assertEqual(WaitOutcome.UNCONFIRMED);
      expect(statusCalls).assertEqual(4);
    });

    it('single_miss_then_found_resets_misses', 0, async () => {
      let round: number = 0;
      let statusCalls: number = 0;
      const queue = async (): Promise<JobDto[]> => {
        round = round + 1;
        if (round === 1) {
          return [];
        }
        return [job('7', 'FINISHED')];
      };
      const status = async (id: string): Promise<string> => {
        statusCalls = statusCalls + 1;
        return 'FINISHED';
      };
      const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
      expect(r).assertEqual(WaitOutcome.SUCCESS);
      expect(statusCalls).assertEqual(0);
      expect(JOB_POLL_MS).assertEqual(800);
      expect(JOB_MAX_ROUNDS).assertEqual(45);
    });
  });
}
