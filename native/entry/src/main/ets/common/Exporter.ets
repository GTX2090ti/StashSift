/**
 * StashSift — 导出文件下载与保存
 *
 * 服务端 exportObjects 产出文件后，客户端用 ApiKey 下载字节流，
 * 再通过系统文件选择器让用户选保存位置（不申请存储权限）。
 */
import { http } from '@kit.NetworkKit'
import { fileIo, picker } from '@kit.CoreFileKit'
import { common } from '@kit.AbilityKit'
import { AppSettings } from '../settings/AppSettings'

export class ExportSaveResult {
  ok: boolean = false
  path: string = ''
  message: string = ''
}

export class Exporter {
  /** 把服务端返回的导出路径/URL 规范成可下载 URL */
  static resolveUrl(base: string, result: string): string {
    if (result.startsWith('http://') || result.startsWith('https://')) {
      return result
    }
    if (result.startsWith('/')) {
      return base + result
    }
    return base + '/download?path=' + encodeURIComponent(result)
  }

  /** 下载导出文件并弹出系统保存选择器 */
  static async downloadAndSave(context: common.UIAbilityContext, url: string,
    fileName: string): Promise<ExportSaveResult> {
    const out: ExportSaveResult = new ExportSaveResult()
    const client = http.createHttp()
    try {
      const apiKey: string = AppSettings.instance.apiKey
      const verify: http.RemoteValidation = AppSettings.instance.verifyTls ? 'system' : 'skip'
      const resp: http.HttpResponse = await client.request(url, {
        method: http.RequestMethod.GET,
        header: { 'ApiKey': apiKey },
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 15000,
        readTimeout: 600000,
        remoteValidation: verify
      })
      if (resp.responseCode !== 200) {
        out.message = 'HTTP ' + resp.responseCode.toString()
        return out
      }
      const bytes: ArrayBuffer = resp.result as ArrayBuffer
      if (bytes === undefined || bytes === null) {
        out.message = '服务器没有返回文件内容'
        return out
      }
      const documentPicker = new picker.DocumentViewPicker(context)
      const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions()
      options.newFileNames = [fileName]
      const uris: string[] = await documentPicker.save(options)
      if (uris.length === 0) {
        out.message = '已取消保存'
        return out
      }
      const file = fileIo.openSync(uris[0],
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(file.fd, bytes)
      fileIo.closeSync(file)
      out.ok = true
      out.path = uris[0]
      return out
    } catch (e) {
      out.message = (e as Error).message
      return out
    } finally {
      client.destroy()
    }
  }
}
