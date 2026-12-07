/**
 * StashSift — 图片磁盘缓存（LRU，上限 200 MB）
 *
 * key = 服务器地址 + '|' + 图片 URL，避免切换档案后串图。
 * 内存缓存（PixelCache）未命中时读盘；下载成功后写盘。
 * 所有磁盘操作都吞异常：缓存不可用时退化为纯网络加载。
 */
import { fileIo } from '@kit.CoreFileKit'
import { util } from '@kit.ArkTS'
import { cryptoFramework } from '@kit.CryptoArchitectureKit'
import { image } from '@kit.ImageKit'

interface DiskEntryDto {
  key: string
  name: string
  size: number
  lastUsed: number
}

class DiskEntry {
  key: string = ''
  name: string = ''
  size: number = 0
  lastUsed: number = 0
}

const MAX_BYTES: number = 200 * 1024 * 1024
const INDEX_FILE: string = 'index.json'

export class ImageDiskCache {
  static instance: ImageDiskCache = new ImageDiskCache()

  private dir: string = ''
  private available: boolean = false
  private entries: Map<string, DiskEntry> = new Map<string, DiskEntry>()
  private totalBytes: number = 0
  private saveQueued: boolean = false

  /** 在 EntryAbility 启动时调用一次 */
  init(cacheDir: string): void {
    if (this.available || cacheDir.length === 0) {
      return
    }
    try {
      this.dir = cacheDir + '/stashsift_img'
      if (!fileIo.accessSync(this.dir)) {
        fileIo.mkdirSync(this.dir)
      }
      this.loadIndex()
      this.available = true
    } catch (e) {
      this.available = false
      console.error('[ImageDiskCache] init failed')
    }
  }

  private loadIndex(): void {
    try {
      const path: string = this.dir + '/' + INDEX_FILE
      if (!fileIo.accessSync(path)) {
        return
      }
      const raw: string = fileIo.readTextSync(path)
      if (raw.length === 0) {
        return
      }
      const arr = JSON.parse(raw) as DiskEntryDto[]
      for (let i = 0; i < arr.length; i++) {
        const d: DiskEntryDto = arr[i]
        const e: DiskEntry = new DiskEntry()
        e.key = d.key
        e.name = d.name
        e.size = d.size
        e.lastUsed = d.lastUsed
        const f: string = this.dir + '/' + e.name
        if (e.name.length === 0 || !fileIo.accessSync(f)) {
          continue
        }
        this.entries.set(e.key, e)
        this.totalBytes = this.totalBytes + e.size
      }
    } catch (e) {
      this.entries = new Map<string, DiskEntry>()
      this.totalBytes = 0
    }
  }

  private saveIndex(): void {
    if (!this.available || this.saveQueued) {
      return
    }
    this.saveQueued = true
    // 聚合同一轮写入，避免每张图都同步写一次索引
    setTimeout(() => {
      this.saveQueued = false
      try {
        const dtos: DiskEntryDto[] = []
        this.entries.forEach((e: DiskEntry) => {
          const dto: DiskEntryDto = {
            'key': e.key,
            'name': e.name,
            'size': e.size,
            'lastUsed': e.lastUsed
          }
          dtos.push(dto)
        })
        const fd: fileIo.File = fileIo.openSync(this.dir + '/' + INDEX_FILE,
          fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
        fileIo.writeSync(fd.fd, JSON.stringify(dtos))
        fileIo.closeSync(fd)
      } catch (e) {
        console.error('[ImageDiskCache] saveIndex failed')
      }
    }, 1200)
  }

  private async hashKey(key: string): Promise<string> {
    try {
      const md: cryptoFramework.Md = cryptoFramework.createMd('SHA256')
      await md.update({ data: new util.TextEncoder().encodeInto(key) })
      const out: cryptoFramework.DataBlob = await md.digest()
      const bytes: Uint8Array = out.data
      let hex: string = ''
      for (let i = 0; i < bytes.length; i++) {
        const v: number = bytes[i]
        hex = hex + (v < 16 ? '0' : '') + v.toString(16)
      }
      return hex
    } catch (e) {
      // 哈希失败时退化为简单的长度 + 字符和，避免缓存完全不可用
      let sum: number = 0
      for (let i = 0; i < key.length; i++) {
        sum = (sum * 31 + key.charCodeAt(i)) >>> 0
      }
      return 'f' + key.length.toString() + '_' + sum.toString(16)
    }
  }

  private touch(e: DiskEntry): void {
    e.lastUsed = Date.now()
    // Map 的插入顺序当 LRU 队列：先删再插，把刚用过的移到队尾
    this.entries.delete(e.key)
    this.entries.set(e.key, e)
  }

  /** 读盘并解码；未命中 / 失败返回 null */
  async getPixel(key: string): Promise<image.PixelMap | null> {
    if (!this.available) {
      return null
    }
    const e: DiskEntry | undefined = this.entries.get(key)
    if (e === undefined) {
      return null
    }
    const path: string = this.dir + '/' + e.name
    try {
      if (!fileIo.accessSync(path)) {
        this.entries.delete(key)
        this.totalBytes = this.totalBytes - e.size
        return null
      }
      const stat: fileIo.Stat = fileIo.statSync(path)
      if (stat.size <= 0) {
        return null
      }
      const fd: fileIo.File = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY)
      const buf: ArrayBuffer = new ArrayBuffer(stat.size)
      fileIo.readSync(fd.fd, buf)
      fileIo.closeSync(fd)
      const src: image.ImageSource = image.createImageSource(buf)
      const pm: image.PixelMap = await src.createPixelMap()
      this.touch(e)
      return pm
    } catch (err) {
      console.error('[ImageDiskCache] read failed')
      return null
    }
  }

  /** 下载成功后写盘；失败静默 */
  async put(key: string, bytes: ArrayBuffer): Promise<void> {
    if (!this.available || bytes.byteLength === 0) {
      return
    }
    try {
      const name: string = await this.hashKey(key) + '.img'
      const path: string = this.dir + '/' + name
      const fd: fileIo.File = fileIo.openSync(path,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(fd.fd, bytes)
      fileIo.closeSync(fd)

      const old: DiskEntry | undefined = this.entries.get(key)
      if (old !== undefined) {
        this.totalBytes = this.totalBytes - old.size
      }
      const e: DiskEntry = new DiskEntry()
      e.key = key
      e.name = name
      e.size = bytes.byteLength
      e.lastUsed = Date.now()
      this.entries.delete(key)
      this.entries.set(key, e)
      this.totalBytes = this.totalBytes + e.size
      this.evict()
      this.saveIndex()
    } catch (err) {
      console.error('[ImageDiskCache] write failed')
    }
  }

  /** 超出上限时从最旧开始删文件 */
  private evict(): void {
    while (this.totalBytes > MAX_BYTES && this.entries.size > 0) {
      const firstKey: string | undefined = this.entries.keys().next().value
      if (firstKey === undefined) {
        return
      }
      const e: DiskEntry | undefined = this.entries.get(firstKey)
      this.entries.delete(firstKey)
      if (e === undefined) {
        continue
      }
      this.totalBytes = this.totalBytes - e.size
      try {
        const p: string = this.dir + '/' + e.name
        if (fileIo.accessSync(p)) {
          fileIo.unlinkSync(p)
        }
      } catch (err) {
        console.error('[ImageDiskCache] evict failed')
      }
    }
  }
}