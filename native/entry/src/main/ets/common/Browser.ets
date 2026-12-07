/**
 * StashSift — 用系统浏览器打开链接
 *
 * 首选 UIAbilityContext.openLink（API 12+，系统会挑默认浏览器），
 * 失败时回退到 Want 的 viewData 隐式能力，兼容未实现 openLink 的环境。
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
  // 首选官方 openLink（API 12+，系统按默认浏览器打开）
  try {
    await ctx.openLink(uri)
    return true
  } catch (e) {
    const err: BusinessError = e as BusinessError
    console.warn('[Browser] openLink failed, fallback to Want: ' +
      (err === undefined ? '' : err.message))
  }
  // 兜底：Want viewData 隐式拉起浏览器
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