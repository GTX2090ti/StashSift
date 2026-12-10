/**
 * StashSift — 鉴权图片组件（对齐原版 AuthImage）
 *
 * Stash 的封面接口需要 ApiKey 请求头，ArkUI 的 Image 组件不能带自定义头，
 * 所以这里用 http 取字节流 → 解码成 PixelMap → 内存缓存。
 */
import { http } from '@kit.NetworkKit'
import { image } from '@kit.ImageKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { AppSettings } from '../settings/AppSettings'
import { ImageDiskCache } from '../common/ImageDiskCache'

/**
 * 缓存条目：一张被实例共用的像素图 + 引用计数。
 * 多个 AuthImage 可能指向同一个 URL（详情页头像卡和垫底大图就是这样），
 * 所以像素图只能在最后一个使用者归还后才 release。
 */
class PixelEntry {
  readonly url: string
  readonly pm: image.PixelMap
  refs: number = 0
  retired: boolean = false

  constructor(url: string, pm: image.PixelMap) {
    this.url = url
    this.pm = pm
  }
}

/** 全局像素图缓存（按 URL，最多 120 张） */
class PixelCache {
  private static instance: PixelCache = new PixelCache()
  private map: Map<string, PixelEntry> = new Map<string, PixelEntry>()
  private inflight: Map<string, Promise<image.PixelMap | null>> = new Map<string, Promise<image.PixelMap | null>>()
  private max: number = 120

  static get(): PixelCache {
    return PixelCache.instance
  }

  /** 命中缓存并占一份引用；已退役的条目不算命中 */
  acquire(url: string): PixelEntry | undefined {
    const e: PixelEntry | undefined = this.map.get(url)
    if (e === undefined || e.retired) {
      return undefined
    }
    e.refs = e.refs + 1
    return e
  }

  /** 归还一份引用：还有别人拿着就不动，最后一个走且已退役才真正 release */
  release(entry: PixelEntry): void {
    if (entry.refs > 0) {
      entry.refs = entry.refs - 1
    }
    if (entry.refs === 0 && entry.retired) {
      entry.pm.release()
    }
  }

  /**
   * 退役：把条目从查找表摘掉，下次取这个 URL 会重新下载。
   * 但正被渲染的旧图仍然有效 —— 等它最后一个使用者 release 时才释放内存。
   */
  retire(url: string): void {
    const e: PixelEntry | undefined = this.map.get(url)
    if (e === undefined) {
      return
    }
    this.map.delete(url)
    e.retired = true
    if (e.refs === 0) {
      e.pm.release()
    }
  }

  /** 登记新下载的图（refs 由调用 obtain 的实例占） */
  private store(url: string, pm: image.PixelMap): PixelEntry {
    if (this.map.size >= this.max) {
      // 超限时退役最旧一张：被引用中的图不会因此失效
      const first: string | undefined = this.map.keys().next().value
      if (first !== undefined) {
        this.retire(first)
      }
    }
    const entry: PixelEntry = new PixelEntry(url, pm)
    this.map.set(url, entry)
    return entry
  }

  /**
   * 取图：force=true 表示绕过缓存重新下载（旧图对正在渲染的实例仍然有效）。
   * 同一 URL 的并发请求合流成一次下载。
   */
  async obtain(url: string, apiKey: string, force: boolean): Promise<PixelEntry | null> {
    if (url.length === 0) {
      return null
    }
    if (force) {
      this.retire(url)
    }
    const hit: PixelEntry | undefined = this.acquire(url)
    if (hit !== undefined) {
      return hit
    }
    // 内存未命中：先试磁盘（force 刷新时跳过，走网络拿新图）
    if (!force) {
      const diskPm: image.PixelMap | null = await ImageDiskCache.instance.getPixel(this.diskKey(url))
      if (diskPm !== null) {
        let diskEntry: PixelEntry | undefined = this.map.get(url)
        if (diskEntry === undefined) {
          diskEntry = this.store(url, diskPm)
        } else if (diskEntry.pm !== diskPm) {
          diskPm.release()
        }
        diskEntry.refs = diskEntry.refs + 1
        return diskEntry
      }
    }
    let task: Promise<image.PixelMap | null> | undefined = this.inflight.get(url)
    if (task === undefined) {
      task = this.download(url, apiKey)
      this.inflight.set(url, task)
      const started: Promise<image.PixelMap | null> = task
      started.then(() => {
        if (this.inflight.get(url) === started) {
          this.inflight.delete(url)
        }
      }).catch(() => {
        if (this.inflight.get(url) === started) {
          this.inflight.delete(url)
        }
      })
    }
    const pm: image.PixelMap | null = await task
    if (pm === null) {
      return null
    }
    let entry: PixelEntry | undefined = this.map.get(url)
    if (entry === undefined) {
      entry = this.store(url, pm)
    } else if (entry.pm !== pm) {
      // 等待期间别人已经换了一张，这张多余的自己收掉
      pm.release()
    }
    entry.refs = entry.refs + 1
    return entry
  }

  /** 磁盘缓存 key：服务器地址 + 图片 URL（切换档案不串图） */
  private diskKey(url: string): string {
    return AppSettings.instance.baseUrl + '|' + url
  }

  /** 真正发请求 + 解码；不加缓存，由 obtain 统一登记 */
  private async download(url: string, apiKey: string): Promise<image.PixelMap | null> {
    const req = http.createHttp()
    try {
      const remoteValidation: http.RemoteValidation = AppSettings.instance.verifyTls ? 'system' : 'skip'
      const resp: http.HttpResponse = await req.request(url, {
        method: http.RequestMethod.GET,
        header: { 'ApiKey': apiKey },
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 15000,
        readTimeout: 20000,
        remoteValidation: remoteValidation
      })
      if (resp.responseCode !== 200) {
        return null
      }
      const buf: ArrayBuffer = resp.result as ArrayBuffer
      const src: image.ImageSource = image.createImageSource(buf)
      const pm: image.PixelMap = await src.createPixelMap()
      // 下载成功后写盘（LRU 200MB）；失败静默降级为纯内存缓存
      await ImageDiskCache.instance.put(this.diskKey(url), buf)
      return pm
    } catch (e) {
      console.error('[AuthImage] load failed: ' + (e as BusinessError).message)
      return null
    } finally {
      req.destroy()
    }
  }
}

/** 图片地址重写（对齐原版 rewriteImage） */
export function rewriteImage(raw: string, base: string): string {
  if (raw.length === 0) {
    return raw
  }
  const bs: string = AppSettings.normalizeBase(base)
  let out: string = raw
  const isAbs: boolean = out.startsWith('http://') || out.startsWith('https://')
  if (!isAbs) {
    if (bs.length === 0) {
      return out
    }
    out = bs + (out.startsWith('/') ? out : '/' + out)
    return out
  }
  if (bs.length === 0) {
    return out
  }
  const schemeEnd: number = out.indexOf('://')
  if (schemeEnd < 0) {
    return out
  }
  const afterScheme: string = out.substring(schemeEnd + 3)
  const hostEnd: number = afterScheme.indexOf('/')
  const rawHost: string = hostEnd < 0 ? afterScheme : afterScheme.substring(0, hostEnd)
  const bsSchemeEnd: number = bs.indexOf('://')
  if (bsSchemeEnd < 0) {
    return out
  }
  const bsAfter: string = bs.substring(bsSchemeEnd + 3)
  const bsHostEnd: number = bsAfter.indexOf('/')
  const bsHost: string = bsHostEnd < 0 ? bsAfter : bsAfter.substring(0, bsHostEnd)
  if (rawHost !== bsHost) {
    const rawPath: string = hostEnd < 0 ? '/' : afterScheme.substring(hostEnd)
    out = bs + rawPath
  }
  return out
}

/**
 * 取图片像素图（带缓存）。只给一次性用途，组件请直接用 AuthImage ——
 * 它会按组件生命周期持有 / 归还引用。
 */
export async function loadPixel(url: string, apiKey: string, force: boolean = false): Promise<image.PixelMap | null> {
  const entry: PixelEntry | null = await PixelCache.get().obtain(url, apiKey, force)
  if (entry === null) {
    return null
  }
  const pm: image.PixelMap = entry.pm
  // 只是借用一下像素图，立刻把引用还回去（缓存仍持有这张图）
  PixelCache.get().release(entry)
  return pm
}

/**
 * 鉴权图片组件。
 * 用法：AuthImage({ rawPath: scene.poster, coverHeight: 0 })
 */
@Component
export struct AuthImage {
  /** 地址变化（刮削后封面 URL 会带新的 ?t=）时重新拉图 */
  @Prop @Watch('onPathChanged') rawPath: string = ''
  @State pm: image.PixelMap | undefined = undefined
  @State loaded: boolean = false
  /** 全局数据版本：任意写回（刮削/编辑/合并）都会 bump，用它刷新头像缓存 */
  @StorageProp('sceneVersion') @Watch('onDataChanged') dataVersion: number = 0
  /** 当前持有的缓存条目；组件销毁时归还，避免把别人在用的图 release 掉 */
  private held: PixelEntry | undefined = undefined
  /** 请求序号：地址/版本连续变化时只认最后一次结果，避免旧图盖新图 */
  private seq: number = 0

  aboutToAppear(): void {
    this.fetch(false)
  }

  aboutToDisappear(): void {
    this.seq = this.seq + 1
    const old: PixelEntry | undefined = this.held
    this.held = undefined
    if (old !== undefined) {
      PixelCache.get().release(old)
    }
  }

  onPathChanged(): void {
    this.pm = undefined
    this.loaded = false
    this.fetch(false)
  }

  /** 数据写回后重新拉图：绕过 URL 缓存，避免同名 ?t= 命中旧像素图 */
  onDataChanged(): void {
    if (this.rawPath.length === 0) {
      return
    }
    this.fetch(true)
  }

  /** 外部数据变化时需要重新拉图 */
  onDidBuild(): void {
  }

  private fetch(force: boolean): void {
    const path: string = this.rawPath
    if (path.length === 0) {
      this.loaded = true
      return
    }
    const seq: number = this.seq + 1
    this.seq = seq
    const url: string = rewriteImage(path, AppSettings.instance.baseUrl)
    // 组件重建时内存缓存通常已有这张图：同步命中并先渲染，避免首帧灰色占位闪一下。
    // 只读内存缓存，不做同步磁盘 IO。
    if (!force) {
      const hit: PixelEntry | undefined = PixelCache.get().acquire(url)
      if (hit !== undefined) {
        this.applyEntry(hit)
        return
      }
    }
    this.fetchAsync(url, seq, force)
  }

  /** 持有像素图并显示（替换旧图时归还旧引用） */
  private applyEntry(entry: PixelEntry): void {
    const old: PixelEntry | undefined = this.held
    this.held = entry
    this.pm = entry.pm
    this.loaded = true
    if (old !== undefined && old !== entry) {
      PixelCache.get().release(old)
    }
  }

  private async fetchAsync(url: string, seq: number, force: boolean): Promise<void> {
    const entry: PixelEntry | null = await PixelCache.get().obtain(url, AppSettings.instance.apiKey, force)
    // 期间又发起了新请求或组件已销毁：这次结果没人要，归还引用
    if (seq !== this.seq) {
      if (entry !== null) {
        PixelCache.get().release(entry)
      }
      return
    }
    if (entry === null) {
      this.loaded = true
      return
    }
    this.applyEntry(entry)
  }

  /** 安全模式：全局模糊成人图像 */
  @StorageProp('safeMode') safeMode: boolean = false

  build() {
    Stack() {
      if (this.pm !== undefined) {
        Image(this.pm)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .blur(this.safeMode ? 24 : 0)
      } else {
        Column() {
          SymbolGlyph($r('sys.symbol.film'))
            .fontSize(24)
            .fontColor(['#33000000'])
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#FFF0F0F2')
      }
    }
    .width('100%')
    .height('100%')
    .clip(true)
  }
}