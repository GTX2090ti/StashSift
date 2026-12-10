/**
 * StashSift — 轻触觉反馈
 *
 * 需要在 module.json5 里申请 ohos.permission.VIBRATE，否则调用会被系统拒绝。
 */
import { vibrator } from '@kit.SensorServiceKit'

/** 兜底：按时长震 15ms；设备不支持震动时静默忽略 */
function fallbackVibrate(): void {
  try {
    vibrator.startVibration({ type: 'time', duration: 15 }, { usage: 'touch' }).catch(() => {
      // 静默忽略：没有马达 / 无权限
    })
  } catch (e) {
    // 静默忽略：没有马达 / 无权限
  }
}

/** 轻点一下：短促震动（用于收藏等即时操作） */
export function tapFeedback(): void {
  try {
    // 预置效果：计时器轻震，最接近「轻点」
    vibrator.startVibration({
      type: 'preset',
      effectId: 'haptic.clock.timer',
      count: 1,
      intensity: 50
    }, { usage: 'touch' }).catch(() => {
      fallbackVibrate()
    })
  } catch (e) {
    fallbackVibrate()
  }
}
