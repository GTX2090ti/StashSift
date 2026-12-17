import { describe, it, expect } from '@ohos/hypium';
import { TasksViewState, pollBackoffMs, shouldShowError, resolveTasksViewState, FAIL_THRESHOLD } from '../main/ets/common/TasksState';

export default function tasksStateTest() {
  describe('TasksState', () => {
    it('backoff_ladder_and_cap', 0, () => {
      expect(pollBackoffMs(0)).assertEqual(3000);
      expect(pollBackoffMs(1)).assertEqual(6000);
      expect(pollBackoffMs(2)).assertEqual(12000);
      expect(pollBackoffMs(3)).assertEqual(30000);
      expect(pollBackoffMs(4)).assertEqual(30000);
      expect(pollBackoffMs(100)).assertEqual(30000);
      expect(pollBackoffMs(-1)).assertEqual(3000);
    });

    it('fail_threshold_is_three', 0, () => {
      expect(FAIL_THRESHOLD).assertEqual(3);
      expect(shouldShowError(0)).assertFalse();
      expect(shouldShowError(1)).assertFalse();
      expect(shouldShowError(2)).assertFalse();
      expect(shouldShowError(3)).assertTrue();
      expect(shouldShowError(4)).assertTrue();
    });

    it('not_loaded_yet_is_retrying_not_idle', 0, () => {
      // 首次尚未返回：loading
      expect(resolveTasksViewState(true, false, 0, '')).assertEqual(TasksViewState.LOADING);
      // 首次失败 1~2 次（未达阈值、未成功加载过）：显示正在重试，不能显示空闲
      expect(resolveTasksViewState(false, false, 0, '')).assertEqual(TasksViewState.RETRYING);
    });

    it('loaded_empty_is_idle', 0, () => {
      expect(resolveTasksViewState(false, true, 0, '')).assertEqual(TasksViewState.IDLE);
    });

    it('first_load_failure_after_threshold_is_error', 0, () => {
      expect(resolveTasksViewState(false, false, 0, '加载失败：网络错误')).assertEqual(TasksViewState.ERROR);
      expect(resolveTasksViewState(false, true, 0, '加载失败：网络错误')).assertEqual(TasksViewState.ERROR);
    });

    it('jobs_present_is_list_even_with_error_banner', 0, () => {
      expect(resolveTasksViewState(false, true, 3, '')).assertEqual(TasksViewState.LIST);
      expect(resolveTasksViewState(false, true, 3, '加载失败：稍后重试')).assertEqual(TasksViewState.LIST);
    });

    it('loading_wins_over_cached_jobs', 0, () => {
      expect(resolveTasksViewState(true, true, 2, '')).assertEqual(TasksViewState.LOADING);
    });
  });
}
