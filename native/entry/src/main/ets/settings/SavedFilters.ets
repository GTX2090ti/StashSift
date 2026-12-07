/**
 * StashSift — 已保存的短片筛选器
 *
 * 只存短片筛选（SceneFilterState）的字段，本地 Preferences 持久化。
 */
import { preferences } from '@kit.ArkData'
import { common } from '@kit.AbilityKit'
import { SceneFilterState } from '../models/SceneFilter'

export interface SavedFilterDto {
  name: string
  rating100: number
  durationMin: number
  durationMax: number
  resolution: string
  organized: number
  dateAfter: string
  dateBefore: string
  studioIds: string[]
  performerIds: string[]
  tagIds: string[]
}

export class SavedFilter {
  name: string = ''
  rating100: number = 0
  durationMin: number = 0
  durationMax: number = 0
  resolution: string = ''
  organized: number = -1
  dateAfter: string = ''
  dateBefore: string = ''
  studioIds: string[] = []
  performerIds: string[] = []
  tagIds: string[] = []

  static fromState(name: string, s: SceneFilterState): SavedFilter {
    const f: SavedFilter = new SavedFilter()
    f.name = name
    f.rating100 = s.rating100
    f.durationMin = s.durationMin
    f.durationMax = s.durationMax
    f.resolution = s.resolution
    f.organized = s.organized
    f.dateAfter = s.dateAfter
    f.dateBefore = s.dateBefore
    f.studioIds = s.studioIds.slice()
    f.performerIds = s.performerIds.slice()
    f.tagIds = s.tagIds.slice()
    return f
  }

  static fromDto(d: SavedFilterDto): SavedFilter {
    const f: SavedFilter = new SavedFilter()
    f.name = d.name === undefined || d.name === null ? '' : d.name
    f.rating100 = d.rating100 === undefined || d.rating100 === null ? 0 : d.rating100
    f.durationMin = d.durationMin === undefined || d.durationMin === null ? 0 : d.durationMin
    f.durationMax = d.durationMax === undefined || d.durationMax === null ? 0 : d.durationMax
    f.resolution = d.resolution === undefined || d.resolution === null ? '' : d.resolution
    f.organized = d.organized === undefined || d.organized === null ? -1 : d.organized
    f.dateAfter = d.dateAfter === undefined || d.dateAfter === null ? '' : d.dateAfter
    f.dateBefore = d.dateBefore === undefined || d.dateBefore === null ? '' : d.dateBefore
    f.studioIds = d.studioIds === undefined || d.studioIds === null ? [] : d.studioIds
    f.performerIds = d.performerIds === undefined || d.performerIds === null ? [] : d.performerIds
    f.tagIds = d.tagIds === undefined || d.tagIds === null ? [] : d.tagIds
    return f
  }

  toDto(): SavedFilterDto {
    const dto: SavedFilterDto = {
      'name': this.name,
      'rating100': this.rating100,
      'durationMin': this.durationMin,
      'durationMax': this.durationMax,
      'resolution': this.resolution,
      'organized': this.organized,
      'dateAfter': this.dateAfter,
      'dateBefore': this.dateBefore,
      'studioIds': this.studioIds,
      'performerIds': this.performerIds,
      'tagIds': this.tagIds
    }
    return dto
  }

  activeCount(): number {
    let n: number = 0
    if (this.rating100 > 0) {
      n = n + 1
    }
    if (this.durationMin > 0 || this.durationMax > 0) {
      n = n + 1
    }
    if (this.resolution.length > 0) {
      n = n + 1
    }
    if (this.organized >= 0) {
      n = n + 1
    }
    if (this.dateAfter.length > 0 || this.dateBefore.length > 0) {
      n = n + 1
    }
    if (this.studioIds.length > 0) {
      n = n + 1
    }
    if (this.performerIds.length > 0) {
      n = n + 1
    }
    if (this.tagIds.length > 0) {
      n = n + 1
    }
    return n
  }

  applyTo(s: SceneFilterState): void {
    s.rating100 = this.rating100
    s.durationMin = this.durationMin
    s.durationMax = this.durationMax
    s.resolution = this.resolution
    s.organized = this.organized
    s.dateAfter = this.dateAfter
    s.dateBefore = this.dateBefore
    s.studioIds = this.studioIds.slice()
    s.performerIds = this.performerIds.slice()
    s.tagIds = this.tagIds.slice()
  }
}

export class SavedFilterStore {
  static instance: SavedFilterStore = new SavedFilterStore()

  private static readonly STORE_NAME: string = 'stashgo_saved_filters'
  private prefs: preferences.Preferences | null = null
  private ctx: common.UIAbilityContext | null = null
  private loaded: boolean = false
  items: SavedFilter[] = []

  async ensure(ctx: common.UIAbilityContext): Promise<void> {
    this.ctx = ctx
    if (this.loaded) {
      return
    }
    this.loaded = true
    try {
      this.prefs = await preferences.getPreferences(ctx, SavedFilterStore.STORE_NAME)
      const raw: preferences.ValueType = await this.prefs.get('filters_v1', '')
      const rawStr: string = raw as string
      if (rawStr.length > 0) {
        const arr = JSON.parse(rawStr) as SavedFilterDto[]
        const list: SavedFilter[] = []
        for (let i = 0; i < arr.length; i++) {
          list.push(SavedFilter.fromDto(arr[i]))
        }
        this.items = list
      }
    } catch (e) {
      this.prefs = null
      this.items = []
      console.error('[SavedFilterStore] load failed')
    }
  }

  has(name: string): boolean {
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].name === name) {
        return true
      }
    }
    return false
  }

  /** 保存并返回是否覆盖了同名项 */
  async save(name: string, state: SceneFilterState): Promise<boolean> {
    const f: SavedFilter = SavedFilter.fromState(name, state)
    let overwrote: boolean = false
    const out: SavedFilter[] = []
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].name === name) {
        out.push(f)
        overwrote = true
      } else {
        out.push(this.items[i])
      }
    }
    if (!overwrote) {
      out.push(f)
    }
    this.items = out
    await this.flush()
    return overwrote
  }

  async remove(name: string): Promise<void> {
    const out: SavedFilter[] = []
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].name !== name) {
        out.push(this.items[i])
      }
    }
    this.items = out
    await this.flush()
  }

  private async flush(): Promise<void> {
    if (this.prefs === null) {
      return
    }
    try {
      const dtos: SavedFilterDto[] = []
      for (let i = 0; i < this.items.length; i++) {
        dtos.push(this.items[i].toDto())
      }
      await this.prefs.put('filters_v1', JSON.stringify(dtos))
      await this.prefs.flush()
    } catch (e) {
      console.error('[SavedFilterStore] flush failed')
    }
  }
}