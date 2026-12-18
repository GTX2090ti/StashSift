/**
 * StashSift — 列表行 key 表（纯逻辑，便于单测）
 *
 * 渲染前一次性算好每一行的 key（与 rows() 同一批），ForEach 的 key 回调只按下标取，
 * 每行 O(1)：不再在 key 回调里重新过滤整个列表、也不再逐行查表拼基 key。
 *
 * 重复项（id + 归一化来源 + 版本 + 状态完全相同）的区分后缀在这一次遍历里定好，
 * 序号按列表顺序分配；重排后同一行（对象相同）的 key 不变，只有彼此无法区分的
 * 完全重复项才会互换后缀（它们渲染内容一致，互换无副作用）。
 */
import { PackageDto } from '../models/Models'

export class RowKeyTable {
  private keys: string[] = []
  private byRow: Map<PackageDto, string> = new Map<PackageDto, string>()

  /**
   * 行 key 基：id + 归一化来源 + 当前版本 + 状态。
   * state 由调用方从 ScraperIndex 查表得到（已装行 = 可更新到的版本，可安装行 = 安装状态），
   * 版本 / 状态翻转时 key 随之变化，行会重建，避免「更新到」按钮陈旧渲染。
   */
  static base(id: string, normalizedSource: string, version: string, state: string): string {
    return id + '|' + normalizedSource + '|' + version + '|' + state
  }

  /** 按 rows 顺序分配 key；bases 与 rows 同序（调用方算好的基 key） */
  build(rows: PackageDto[], bases: string[]): void {
    // 每次都从空表重建：rows 往往是新数组，不清空会让旧 PackageDto → key 映射一直残留，
    // keyOf() 可能读到上一轮已不在列表里的陈旧对象
    this.byRow.clear()
    const seen: Map<string, number> = new Map<string, number>()
    const next: string[] = []
    const n: number = rows.length < bases.length ? rows.length : bases.length
    for (let i = 0; i < n; i++) {
      const base: string = bases[i]
      const prev: number | undefined = seen.get(base)
      const dup: number = prev === undefined ? 0 : prev
      seen.set(base, dup + 1)
      const key: string = dup === 0 ? base : base + '|#' + dup.toString()
      next.push(key)
      this.byRow.set(rows[i], key)
    }
    this.keys = next
  }

  /** 第 idx 行的 key（O(1)）；越界时返回空串，调用方自行兜底 */
  keyAt(idx: number): string {
    return idx >= 0 && idx < this.keys.length ? this.keys[idx] : ''
  }

  /** 按行对象取 key（O(1)），供用例与兜底使用 */
  keyOf(p: PackageDto): string {
    const v: string | undefined = this.byRow.get(p)
    return v === undefined ? '' : v
  }

  size(): number {
    return this.keys.length
  }
}
