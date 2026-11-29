/**
 * StashSift — 用系统浏览器打开链接
 *
 * ArkTS 里 Image/Text 不能直接当超链接用，走 Want 的 viewData 隐式能力，
 * 由系统挑起已安装的浏览器（或应用内浏览器能力）。
 */
import { common, Want } from '@kit.AbilityKit'
import { BusinessError } from '@kit.BasicServicesKit'

/** 打开链接；成功返回 true，失败返回 false（调用方降级为复制网址） */
export async function openInBrowser(ctx: common.UIAbilityContext, url: string): Promise<boolean> {
  let uri: string = url === null || url === undefined ? '' : url.trim()
  if (uri.length === 0) {
    return false
  }
  // 协议判断要忽略大小写：HTTP:// 也是合法 URL，别拼成 https://HTTP://…
  const lower: string = uri.toLowerCase()
  if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
    uri = 'https://' + uri
  }
  const want: Want = {
    action: 'ohos.want.action.viewData',
    entities: ['entity.system.browsable'],
    uri: uri
  }
  try {
    await ctx.startAbility(want)
    return true
  } catch (e) {
    const err: BusinessError = e as BusinessError
    console.error('[Browser] startAbility failed: ' + (err === undefined ? '' : err.message))
    return false
  }
}
