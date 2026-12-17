import { describe, it, expect } from '@ohos/hypium';
import { JobDto } from '../main/ets/models/Models';
import {
  JobWait,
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

    it('queue_failed_cancelled_stopped_failure', 0, async () => {
      const states: string[] = ['FAILED', 'CANCELLED', 'STOPPED'];
      for (let i = 0; i < states.length; i++) {
        const st: string = states[i];
        const queue = async (): Promise<JobDto[]> => [job('7', st)];
        const status = async (id: string): Promise<string> => '';
        const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
        expect(r).assertEqual(WaitOutcome.FAILED);
      }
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
      const states: string[] = ['FAILED', 'CANCELLED', 'STOPPED'];
      for (let i = 0; i < states.length; i++) {
        const st: string = states[i];
        const queue = async (): Promise<JobDto[]> => [];
        const status = async (id: string): Promise<string> => st;
        const r: WaitOutcome = await JobWait.wait('7', queue, status, noSleep);
        expect(r).assertEqual(WaitOutcome.FAILED);
      }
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
