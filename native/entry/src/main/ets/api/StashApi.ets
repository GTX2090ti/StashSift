/**
 * StashSift — Stash GraphQL 客户端（ArkTS 原生）
 */
import { http } from '@kit.NetworkKit'
import { util } from '@kit.ArkTS'
import { BusinessError } from '@kit.BasicServicesKit'
import { AppSettings } from '../settings/AppSettings'
import { NetSwitch } from '../common/NetSwitch'
import { PackageDto, SceneGroupRow, PerformerDto, StudioDto, TagDto, GroupDto, PluginTaskDto, SceneDto, JobDto, StatsDto, ScraperDto, ScrapedSceneDto, ScrapedPerformerDto, PluginDto, FolderOption, PerformerUpdate, TagUpdate, StudioUpdate, GroupUpdate, StashBoxSource, IdentifySource } from '../models/Models'
import { SceneHealthDef, sceneHealthFilterJson } from '../models/SceneHealth'
import { CacheRegistry } from '../common/CacheRegistry'
import { GraphQlErrors, GraphQlErrorInspect } from '../common/GraphQlErrors'
import { GraphQlParse, JobQueueParseResult } from '../common/GraphQlParse'
import { L10N_KEY_GRAPHQL_ERROR_FALLBACK, L10N_KEY_GRAPHQL_PARSE_ERROR } from '../common/L10nKeys'
import { L10n } from '../settings/L10n'

export class ApiException extends Error {
  /** HTTP 状态码；0 表示非 HTTP 响应（网络错误 / 超时等） */
  statusCode: number = 0
  /** 是否属于可重试的传输类错误（网络错误 / 超时 / HTTP 408 / 429） */
  retryable: boolean = false

  constructor(message: string, retryable: boolean = false, statusCode: number = 0) {
    super(message)
    this.name = 'ApiException'
    this.retryable = retryable
    this.statusCode = statusCode
  }
}

/** 收藏标签（FAVORITE）的状态，用于设置页展示 */
export class FavoriteTagStatus {
  exists: boolean = false
  id: string = ''
  name: string = ''
}

/** findScenes 的一页结果：scenes + 服务端返回的命中总数 */
export class ScenePage {
  scenes: SceneDto[] = []
  count: number = 0
}

interface VersionInner {
  version?: string
}

interface VersionData {
  version?: VersionInner
}

interface VersionEnvelope {
  data?: VersionData
}

interface ScenesPayload {
  count?: number
  scenes?: SceneDto[]
}

interface FindScenesData {
  findScenes?: ScenesPayload
}

interface ScenesEnvelope {
  data?: FindScenesData
}

interface FindSceneData {
  findScene?: SceneDto
}

interface SceneEnvelope {
  data?: FindSceneData
}

interface PerformersPayload {
  count?: number
  performers?: PerformerDto[]
}

interface FindPerformersData {
  findPerformers?: PerformersPayload
}

interface PerformersEnvelope {
  data?: FindPerformersData
}

interface FindPerformerData {
  findPerformer?: PerformerDto
}

interface PerformerEnvelope {
  data?: FindPerformerData
}

interface StudiosPayload {
  count?: number
  studios?: StudioDto[]
}

interface FindStudiosData {
  findStudios?: StudiosPayload
}

interface StudiosEnvelope {
  data?: FindStudiosData
}

interface TagsPayload {
  count?: number
  tags?: TagDto[]
}

interface FindTagsData {
  findTags?: TagsPayload
}

interface TagsEnvelope {
  data?: FindTagsData
}

interface GroupsPayload {
  count?: number
  groups?: TagDto[]
}

interface FindGroupsData {
  findGroups?: GroupsPayload
}

interface GroupsEnvelope {
  data?: FindGroupsData
}

/* ---------- 扩展 envelope ---------- */

interface SceneUpdateData {
  sceneUpdate?: TagDto
}

interface SceneUpdateEnvelope {
  data?: SceneUpdateData
}

interface SceneAddPlayData {
  sceneAddPlay?: SceneAddPlayPayload
}interface SceneAddPlayPayload {
  count?: number
}

interface SceneAddPlayEnvelope {
  data?: SceneAddPlayData
}

/* ---------- 刮削器包安装 ---------- */

interface InstalledPackagesData {
  installedPackages?: PackageDto[] | null
}

interface InstalledPackagesEnvelope {
  data?: InstalledPackagesData
}

interface AvailablePackagesData {
  availablePackages?: PackageDto[] | null
}

interface AvailablePackagesEnvelope {
  data?: AvailablePackagesData
}

/** installPackages / uninstallPackages / updatePackages 都返回一个计数字符串 */
interface PackageMutationData {
  installPackages?: string
  uninstallPackages?: string
  updatePackages?: string
}

interface PackageMutationEnvelope {
  data?: PackageMutationData
}

interface JobQueueData {
  jobQueue?: JobDto[] | null
}

interface JobQueueEnvelope {
  data?: JobQueueData
}

interface StatsData {
  stats?: StatsDto | null
}

interface StatsEnvelope {
  data?: StatsData
}

interface ScrapersData {
  listScrapers?: ScraperDto[]
}

interface ScrapersEnvelope {
  data?: ScrapersData
}

interface ScrapeSceneData {
  scrapeSceneURL?: ScrapedSceneDto
}

interface ScrapeSceneEnvelope {
  data?: ScrapeSceneData
}

interface ScrapeSingleData {
  scrapeSingleScene?: ScrapedSceneDto[]
}

interface ScrapeSingleEnvelope {
  data?: ScrapeSingleData
}

interface ScrapeSceneNameData {
  scrapeSceneByName?: ScrapedSceneDto
}

interface ScrapeSceneNameEnvelope {
  data?: ScrapeSceneNameData
}

interface ScrapeSinglePerformerData {
  scrapeSinglePerformer?: ScrapedPerformerDto[]
}

interface ScrapeSinglePerformerEnvelope {
  data?: ScrapeSinglePerformerData
}

interface ScrapePerformerUrlData {
  scrapePerformerURL?: ScrapedPerformerDto
}

interface ScrapePerformerUrlEnvelope {
  data?: ScrapePerformerUrlData
}

interface PluginsData {
  plugins?: PluginDto[] | null
}

interface PluginsEnvelope {
  data?: PluginsData
}


/** 网络健康 */
export class NetHealth {
  static instance: NetHealth = new NetHealth()
  private failures: number = 0

  noteSuccess(): void {
    this.failures = 0
  }

  noteFailure(reason: string): void {
    this.failures++
    if (this.failures >= 3) {
      console.error('[NetHealth] 连续链路失败: ' + reason)
    }
  }
}

/** 网络日志 */
export interface NetLogEntry {
  category: string
  level: string
  title: string
  message: string
  method: string
  url: string
  status: number
  ms: number
  /** GraphQL 操作名（如 FindScenes / SceneUpdate）；解析不到时为 query / mutation */
  op: string
  /** 本次请求是否成功（HTTP 200 且无异常） */
  ok: boolean
  /** 是否属于可重试的传输类错误（网络错误 / 超时 / HTTP 408 / 429），供网络日志区分错误类型 */
  retryable: boolean
}

/** 按 operation 聚合的请求统计 */
export class OperationStat {
  op: string = ''
  count: number = 0
  okCount: number = 0
  totalMs: number = 0
  maxMs: number = 0
  /** 最近一次失败原因（entries 最新在前，取第一条） */
  lastFailure: string = ''

  avgMs(): number {
    return this.count === 0 ? 0 : Math.round(this.totalMs / this.count)
  }

  successRate(): number {
    return this.count === 0 ? 0 : this.okCount * 100 / this.count
  }
}

export class NetLog {
  static instance: NetLog = new NetLog()
  private entries: NetLogEntry[] = []

  record(e: NetLogEntry): void {
    this.entries.unshift(e)
    if (this.entries.length > 200) {
      this.entries.pop()
    }
  }

  list(): NetLogEntry[] {
    return this.entries
  }

  clear(): void {
    this.entries = []
  }

  /** 按 operation 聚合（最多 200 条内存记录） */
  stats(): OperationStat[] {
    const map: Map<string, OperationStat> = new Map<string, OperationStat>()
    for (let i = 0; i < this.entries.length; i++) {
      const e: NetLogEntry = this.entries[i]
      const key: string = e.op.length > 0 ? e.op : e.title
      let s: OperationStat | undefined = map.get(key)
      if (s === undefined) {
        s = new OperationStat()
        s.op = key
        map.set(key, s)
      }
      s.count = s.count + 1
      if (e.ok) {
        s.okCount = s.okCount + 1
      }
      s.totalMs = s.totalMs + e.ms
      if (e.ms > s.maxMs) {
        s.maxMs = e.ms
      }
      if (!e.ok && s.lastFailure.length === 0) {
        s.lastFailure = e.message.length > 0 ? e.message : ('HTTP ' + e.status.toString())
      }
    }
    const out: OperationStat[] = []
    map.forEach((v: OperationStat) => {
      out.push(v)
    })
    out.sort((a: OperationStat, b: OperationStat) => b.count - a.count)
    return out
  }
}

export class StashApi {
  private baseUrl: string = ''
  private apiKey: string = ''
  /** 临时覆盖设置页里的超时（用于「测试连接」未保存的值）；0 表示跟随 AppSettings */
  private timeoutOverrideSec: number = 0
  /** 临时覆盖 TLS 校验：-1 跟随设置，0 关闭，1 开启 */
  private tlsOverride: number = -1

  constructor(baseUrl: string, apiKey: string, timeoutOverrideSec: number = 0, tlsOverride: number = -1) {
    this.baseUrl = baseUrl
    this.apiKey = apiKey
    this.timeoutOverrideSec = timeoutOverrideSec
    this.tlsOverride = tlsOverride
  }

  /** 普通请求跟随设置页的超时；调用方显式给出的长超时（>=60s，扫描/刮削等）保持不变 */
  private resolveTimeout(requestedMs: number): number {
    if (requestedMs >= 60000) {
      return requestedMs
    }
    const sec: number = this.timeoutOverrideSec > 0
      ? this.timeoutOverrideSec
      : AppSettings.instance.requestTimeoutSec
    if (sec > 0) {
      return sec * 1000
    }
    return requestedMs > 0 ? requestedMs : 60000
  }

  private tlsVerifyEnabled(): boolean {
    if (this.tlsOverride >= 0) {
      return this.tlsOverride === 1
    }
    return AppSettings.instance.verifyTls
  }

  static normalizeBase(base: string): string {
    let s: string = base === null || base === undefined ? '' : base.trim()
    if (s.length === 0) {
      return ''
    }
    if (s.indexOf('://') < 0) {
      s = 'http://' + s
    }
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1)
    }
    return s
  }

  private endpoint(): string {
    return StashApi.normalizeBase(this.baseUrl) + '/graphql'
  }

  private headerMap(): Record<string, string> {
    const h: Record<string, string> = {
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    }
    if (this.apiKey.length > 0) {
      h['ApiKey'] = this.apiKey
    }
    return h
  }

  /** 从 GraphQL 文本里取操作名（FindScenes / SceneUpdate / query / mutation） */
  private static operationName(q: string): string {
    const s: string = q.trim()
    let i: number = 0
    while (i < s.length) {
      const c: string = s.charAt(i)
      if (c === ' ' || c === '\n' || c === '\t' || c === '(' || c === '{') {
        break
      }
      i = i + 1
    }
    const head: string = s.substring(0, i)
    if (head === 'query' || head === 'mutation' || head === 'subscription') {
      let j: number = i
      while (j < s.length) {
        const c: string = s.charAt(j)
        if (c !== ' ' && c !== '\n' && c !== '\t') {
          break
        }
        j = j + 1
      }
      if (j < s.length && s.charAt(j) !== '(' && s.charAt(j) !== '{') {
        let k: number = j
        while (k < s.length) {
          const c: string = s.charAt(k)
          if (c === ' ' || c === '\n' || c === '\t' || c === '(' || c === '{') {
            break
          }
          k = k + 1
        }
        return s.substring(j, k)
      }
      // 匿名 query/mutation：取第一个根字段名，统计才按真实操作聚合
      let b: number = s.indexOf('{')
      if (b >= 0) {
        let f: number = b + 1
        while (f < s.length) {
          const c: string = s.charAt(f)
          if (c !== ' ' && c !== '\n' && c !== '\t') {
            break
          }
          f = f + 1
        }
        let g: number = f
        while (g < s.length) {
          const c: string = s.charAt(g)
          if (c === ' ' || c === '\n' || c === '\t' || c === '(' || c === '{') {
            break
          }
          g = g + 1
        }
        if (g > f) {
          return s.substring(f, g)
        }
      }
      return head
    }
    return head.length > 0 ? head : 'query'
  }

  private async post(q: string, vars: string, timeoutMs: number): Promise<string> {
    const url: string = this.endpoint()
    const body: string = '{"query":' + JSON.stringify(q) + ',"variables":' + vars + '}'
    const op: string = StashApi.operationName(q)
    const started: number = Date.now()
    // 每次请求新建 HttpRequest：一个实例同时只能跑一个请求，全 App 共用会在轮询/并发时直接报错
    const request: http.HttpRequest = http.createHttp()
    const effectiveTimeout: number = this.resolveTimeout(timeoutMs)
    const remoteValidation: http.RemoteValidation = this.tlsVerifyEnabled() ? 'system' : 'skip'
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: this.headerMap(),
      extraData: body,
      connectTimeout: effectiveTimeout,
      readTimeout: effectiveTimeout,
      remoteValidation: remoteValidation
    }
    try {
      let resp: http.HttpResponse
      try {
        resp = await request.request(url, options)
      } catch (e) {
        const msg: string = '网络错误: ' + (e as BusinessError).message
        NetLog.instance.record({
          category: 'GraphQL', level: 'ERROR', title: op, message: msg,
          method: 'POST', url: url, status: 0, ms: Date.now() - started, op: op, ok: false,
          retryable: true
        })
        // 传输类错误（网络 / 超时）：可重试
        throw new ApiException(msg, true, 0)
      }
      const text: string = resp.result === undefined || resp.result === null ? '' : resp.result as string
      if (resp.responseCode !== 200) {
        const msg: string = 'HTTP ' + resp.responseCode + '：' + text.substring(0, 160)
        // 仅 HTTP 408 / 429 可重试；其它 4xx / 5xx 直接抛
        const canRetry: boolean = resp.responseCode === 408 || resp.responseCode === 429
        NetLog.instance.record({
          category: 'GraphQL', level: 'ERROR', title: op, message: msg,
          method: 'POST', url: url, status: resp.responseCode, ms: Date.now() - started, op: op,
          ok: false, retryable: canRetry
        })
        throw new ApiException(msg, canRetry, resp.responseCode)
      }
      NetLog.instance.record({
        category: 'GraphQL', level: 'INFO', title: op, message: '',
        method: 'POST', url: url, status: resp.responseCode, ms: Date.now() - started, op: op,
        ok: true, retryable: false
      })
      return text
    } finally {
      // 请求结束即释放，不留共享实例
      request.destroy()
    }
  }

  private async query(q: string, vars: string, timeoutMs: number): Promise<string> {
    const isMutation: boolean = q.trim().toLowerCase().startsWith('mutation')
    try {
      const text: string = await this.post(q, vars, timeoutMs)
      NetHealth.instance.noteSuccess()
      return text
    } catch (e) {
      const msg: string = (e as Error).message
      // 只对传输类错误（网络/超时）和 HTTP 408、429 重试；4xx/5xx 等确定性错误直接抛
      const canRetry: boolean = !isMutation && e instanceof ApiException && (e as ApiException).retryable
      if (canRetry) {
        const oldBase: string = StashApi.normalizeBase(this.baseUrl)
        // 内网不可用：自动切到外网，再用新地址重试一次
        // autoPick 传 false：探测走 NetSwitch 里 10 秒防抖，不再每次失败都强制探测内外网
        try {
          await NetSwitch.autoPick(false)
          const nb: string = AppSettings.instance.baseUrl
          if (nb.length > 0) {
            this.baseUrl = nb
          }
        } catch (e3) {
          // 切换失败就用原地址
        }
        const newBase: string = StashApi.normalizeBase(this.baseUrl)
        if (newBase.length === 0 || newBase === oldBase) {
          // 新地址与原地址相同（含 10 秒防抖窗口内未切换）：不重试，避免白打一次同一地址
          // 早退也算一次链路失败，记入 NetHealth；保留原错误的 retryable / statusCode
          NetHealth.instance.noteFailure(msg)
          throw new ApiException(msg, (e as ApiException).retryable, (e as ApiException).statusCode)
        }
        try {
          const text: string = await this.post(q, vars, timeoutMs)
          NetHealth.instance.noteSuccess()
          return text
        } catch (e2) {
          const retryMsg: string = (e2 as Error).message
          NetHealth.instance.noteFailure(retryMsg)
          // 重试再失败：保留错误类型（retryable）与 HTTP 状态码，诊断时能区分传输错误 / HTTP 错误
          if (e2 instanceof ApiException) {
            throw new ApiException(retryMsg, (e2 as ApiException).retryable, (e2 as ApiException).statusCode)
          }
          throw new ApiException(retryMsg)
        }
      }
      if (e instanceof ApiException) {
        throw new ApiException(msg, (e as ApiException).retryable, (e as ApiException).statusCode)
      }
      throw new ApiException(msg)
    }
  }

  /** 查询版本 */
  async version(): Promise<string> {
    const gq: string = 'query { version { version } }'
    const text: string = await this.query(gq, '{}', 10000)
    const env = JSON.parse(text) as VersionEnvelope
    const data: VersionData | undefined = env.data
    if (data === undefined) {
      return ''
    }
    const v: VersionInner | undefined = data.version
    if (v === undefined || v.version === undefined) {
      return ''
    }
    return v.version
  }

  /** 短片列表 */
  async findScenes(page: number, perPage: number): Promise<SceneDto[]> {
    const gq: string =
      'query FindScenes($filter: FindFilterType!) { findScenes(filter: $filter) { count scenes {' +
      ' id title date rating100 o_counter play_count organized paths { screenshot webp }' +
      ' studio { id name } performers { id name } tags { id name }' +
      ' files { height duration } captions { caption_type } } } }'
    const vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":"date","direction":"DESC"}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as ScenesEnvelope
    const data: FindScenesData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: ScenesPayload | undefined = data.findScenes
    if (payload === undefined || payload.scenes === undefined) {
      return []
    }
    return payload.scenes
  }

  /** 单个短片 */
  async findScene(id: string): Promise<SceneDto | null> {
    const gq: string =
      'query FindScene($id: ID!) { findScene(id: $id) {' +
      ' id title date rating100 o_counter play_count organized details code director' +
      ' created_at updated_at urls paths { screenshot webp }' +
      ' studio { id name } performers { id name birthdate } tags { id name } groups { group { id name } }' +
      ' captions { caption_type }' +
      ' files { id width height duration size path mod_time basename video_codec audio_codec frame_rate bit_rate' +
      ' fingerprints { type value } } } }'
    const vars: string = '{"id":' + JSON.stringify(id) + '}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as SceneEnvelope
    const data: FindSceneData | undefined = env.data
    if (data === undefined) {
      return null
    }
    const s: SceneDto | undefined = data.findScene
    return s === undefined ? null : s
  }

  /** 演员列表 */
  async findPerformers(page: number, perPage: number): Promise<PerformerDto[]> {
    const gq: string =
      'query FindPerformers($filter: FindFilterType!) { findPerformers(filter: $filter) { count performers {' +
      ' id name image_path gender birthdate rating100 favorite scene_count country ethnicity' +
      ' height_cm details disambiguation alias_list urls eye_color hair_color measurements' +
      ' fake_tits tattoos piercings career_start career_end weight death_date' +
      ' image_count gallery_count group_count o_counter tags { id name } } } }'
    const vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":"name","direction":"ASC"}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as PerformersEnvelope
    const data: FindPerformersData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: PerformersPayload | undefined = data.findPerformers
    if (payload === undefined || payload.performers === undefined) {
      return []
    }
    return payload.performers
  }

  /** 单个演员 */
  async findPerformer(id: string): Promise<PerformerDto | null> {
    const gq: string =
      'query FindPerformer($id: ID!) { findPerformer(id: $id) {' +
      ' id name image_path gender birthdate country ethnicity height_cm details' +
      ' rating100 favorite scene_count disambiguation alias_list urls eye_color hair_color' +
      ' measurements fake_tits tattoos piercings career_start career_end weight death_date' +
      ' image_count gallery_count group_count o_counter tags { id name } } }'
    const vars: string = '{"id":' + JSON.stringify(id) + '}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as PerformerEnvelope
    const data: FindPerformerData | undefined = env.data
    if (data === undefined) {
      return null
    }
    const p: PerformerDto | undefined = data.findPerformer
    return p === undefined ? null : p
  }

  /** 演员列表（搜索 / 排序） */
  async findPerformersEx(
    page: number, perPage: number, q: string, sort: string, direction: string
  ): Promise<PerformerDto[]> {
    const gq: string =
      'query FindPerformers($filter: FindFilterType!) { findPerformers(filter: $filter) { count performers {' +
      ' id name image_path gender birthdate rating100 favorite scene_count country ethnicity' +
      ' height_cm details disambiguation alias_list urls eye_color hair_color measurements' +
      ' fake_tits tattoos piercings career_start career_end weight death_date' +
      ' image_count gallery_count group_count o_counter tags { id name } } } }'
    let filter: string = '{"page":' + page.toString() + ',"per_page":' + perPage.toString()
    filter = filter + ',"sort":"' + sort + '","direction":"' + direction + '"'
    if (q.length > 0) {
      filter = filter + ',"q":' + JSON.stringify(q)
    }
    filter = filter + '}'
    const vars: string = '{"filter":' + filter + '}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as PerformersEnvelope
    const data: FindPerformersData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: PerformersPayload | undefined = data.findPerformers
    if (payload === undefined || payload.performers === undefined) {
      return []
    }
    return payload.performers
  }

  /** 某演员参演的短片 */
  /** 按标签筛选短片（收藏用） */
  async findScenesByTag(tagId: string, page: number, perPage: number,
    sort: string = 'date', direction: string = 'DESC'): Promise<SceneDto[]> {
    const gq: string =
      'query($filter: FindFilterType!, $sf: SceneFilterType) {' +
      ' findScenes(filter: $filter, scene_filter: $sf) { scenes {' +
      ' id title date rating100 o_counter play_count organized paths { screenshot webp }' +
      ' studio { id name } performers { id name } tags { id name }' +
      ' files { height duration } captions { caption_type } } } }'
    const vars: string = '{"filter":{"page":' + page.toString() +
      ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction) + '}' +
      ',"sf":{"tags":{"value":[' + JSON.stringify(tagId) + '],"modifier":"INCLUDES_ALL"}}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)['findScenes']
    if (payload === undefined || payload === null) {
      return []
    }
    const list = (payload as Record<string, Object>)['scenes']
    if (list === undefined || list === null) {
      return []
    }
    return list as SceneDto[]
  }

  /** 只改标签，不动其他字段 */
  /** 清空短片的关联与链接（工作室/演员/标签/URL） */
  async clearSceneMeta(id: string): Promise<boolean> {
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const input: string = '{"id":' + JSON.stringify(id) +
      ',"studio_id":null,"performer_ids":[],"tag_ids":[],"urls":[]}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时 data 可能仍存在，不能只看 data
    return this.mutationOk(text, 'sceneUpdate')
  }
  /** 设置短片的演员（覆盖） */
  async setScenePerformers(sceneId: string, performerIds: string[]): Promise<boolean> {
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const input: string = '{"id":' + JSON.stringify(sceneId) +
      ',"performer_ids":' + JSON.stringify(performerIds) + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时 data 可能仍存在，不能只看 data
    return this.mutationOk(text, 'sceneUpdate')
  }

  /** 设置短片的工作室 */
  async setSceneStudio(sceneId: string, studioId: string): Promise<boolean> {
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const input: string = '{"id":' + JSON.stringify(sceneId) +
      ',"studio_id":' + JSON.stringify(studioId) + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时 data 可能仍存在，不能只看 data
    return this.mutationOk(text, 'sceneUpdate')
  }

  /** 设置短片所属集合（覆盖） */
  async setSceneGroups(sceneId: string, groupIds: string[]): Promise<boolean> {
    const arr: string = '[' + groupIds.map((g: string, i: number): string => {
      return '{"group_id":' + JSON.stringify(g) + ',"scene_index":' + i.toString() + '}'
    }).join(',') + ']'
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const input: string = '{"id":' + JSON.stringify(sceneId) + ',"groups":' + arr + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时 data 可能仍存在，不能只看 data
    return this.mutationOk(text, 'sceneUpdate')
  }

  /** 批量查询若干短片已属的集合 id */
  async sceneGroupIds(ids: string[]): Promise<SceneGroupRow[]> {
    const gq: string = 'query($ids: [ID!], $filter: FindFilterType!) {' +
      ' findScenes(scene_filter: {id: {value: $ids, modifier: INCLUDES_ALL}}, filter: $filter) {' +
      ' scenes { id groups { group { id } } } } }'
    const vars: string = '{"ids":' + JSON.stringify(ids) + ',"filter":{"page":1,"per_page":-1}}'
    const text: string = await this.query(gq, vars, 20000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    const out: SceneGroupRow[] = []
    if (data === undefined || data === null) {
      return out
    }
    const payload = (data as Record<string, Object>)['findScenes']
    if (payload === undefined || payload === null) {
      return out
    }
    const list = (payload as Record<string, Object>)['scenes']
    if (list === undefined || list === null) {
      return out
    }
    const arr = list as Object[]
    for (let i = 0; i < arr.length; i++) {
      const row = arr[i] as Record<string, Object>
      const rowId = row['id']
      const gids: string[] = []
      const gs = row['groups']
      if (gs !== undefined && gs !== null) {
        const ga = gs as Object[]
        for (let k = 0; k < ga.length; k++) {
          const g = (ga[k] as Record<string, Object>)['group']
          if (g !== undefined && g !== null) {
            const gid = (g as Record<string, Object>)['id']
            if (gid !== undefined && gid !== null) {
              gids.push(gid as string)
            }
          }
        }
      }
      out.push(new SceneGroupRow(rowId === undefined || rowId === null ? '' : rowId as string, gids))
    }
    return out
  }
  async setSceneTags(sceneId: string, tagIds: string[]): Promise<boolean> {
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const input: string = '{"id":' + JSON.stringify(sceneId) +
      ',"tag_ids":' + JSON.stringify(tagIds) + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时 data 可能仍存在，不能只看 data
    return this.mutationOk(text, 'sceneUpdate')
  }
  async findScenesByPerformer(
    performerId: string, page: number, perPage: number, q: string = ''
  ): Promise<SceneDto[]> {
    let gq: string =
      'query FindScenes($filter: FindFilterType!, $sf: SceneFilterType) {' +
      ' findScenes(filter: $filter, scene_filter: $sf) { count scenes {'
    gq = gq + ' id title date rating100 o_counter play_count organized paths { screenshot webp }'
    gq = gq + ' studio { id name } performers { id name } tags { id name }'
    gq = gq + ' files { height duration } captions { caption_type } } } }'
    let filter: string = '{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":"date","direction":"DESC"'
    if (q.length > 0) {
      filter = filter + ',"q":' + JSON.stringify(q)
    }
    filter = filter + '}'
    const sf: string = '{"performers":{"value":[' + JSON.stringify(performerId) +
      '],"modifier":"INCLUDES"}}'
    const vars: string = '{"filter":' + filter + ',"sf":' + sf + '}'
    const text: string = await this.query(gq, vars, 20000)
    const env = JSON.parse(text) as ScenesEnvelope
    const data: FindScenesData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: ScenesPayload | undefined = data.findScenes
    if (payload === undefined || payload.scenes === undefined) {
      return []
    }
    return payload.scenes
  }

  /** 演员收藏开关 */


  /** 收藏的工作室（studio_filter.favorite）；排序由调用方按 SortOption 传入 */
  async findFavoriteStudios(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC'): Promise<StudioDto[]> {
    const gq: string =
      'query FindStudios($filter: FindFilterType!, $sf: StudioFilterType) {' +
      ' findStudios(filter: $filter, studio_filter: $sf) { count studios {' +
      ' id name image_path scene_count rating100 favorite details } } }'
    const vars: string = '{"filter":{"page":' + page.toString() +
      ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction) + '}' +
      ',"sf":{"favorite":true}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)['findStudios']
    if (payload === undefined || payload === null) {
      return []
    }
    const list = (payload as Record<string, Object>)['studios']
    if (list === undefined || list === null) {
      return []
    }
    return list as StudioDto[]
  }
  async studiosForBrowse(): Promise<StudioDto[]> {
    const gq: string =
      'query($filter: FindFilterType!) { findStudios(filter: $filter) { count studios {' +
      ' id name image_path scene_count rating100 favorite } } }'
    const vars: string = '{"filter":{"page":1,"per_page":300,"sort":"name","direction":"ASC"}}'
    const text: string = await this.query(gq, vars, 20000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)['findStudios']
    if (payload === undefined || payload === null) {
      return []
    }
    const list = (payload as Record<string, Object>)['studios']
    if (list === undefined || list === null) {
      return []
    }
    const arr = list as StudioDto[]
    arr.sort((a: StudioDto, b: StudioDto) => {
      const ca: number = a.scene_count === undefined ? 0 : a.scene_count
      const cb: number = b.scene_count === undefined ? 0 : b.scene_count
      return cb - ca
    })
    return arr
  }
  /** 收藏的演员（performer_filter.filter_favorites） */
  async findFavoritePerformers(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC'): Promise<PerformerDto[]> {
    const gq: string =
      'query($filter: FindFilterType!, $pfilter: PerformerFilterType) {' +
      ' findPerformers(filter: $filter, performer_filter: $pfilter) { count performers {' +
      ' id name image_path gender birthdate rating100 favorite scene_count' +
      ' country ethnicity height_cm details disambiguation alias_list urls' +
      ' tags { id name } } } }'
    const vars: string = '{"filter":{"page":' + page.toString() +
      ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction) + '}' +
      ',"pfilter":{"filter_favorites":true}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)['findPerformers']
    if (payload === undefined || payload === null) {
      return []
    }
    const list = (payload as Record<string, Object>)['performers']
    if (list === undefined || list === null) {
      return []
    }
    return list as PerformerDto[]
  }
  /* ---------- 短片收藏（对齐 SJP：收藏 = 打上 FAVORITE 标签） ---------- */

  /** SJP（8097）配置里的 FAVORITE_TAG，两边必须一致 */
  private static readonly FAVORITE_TAG_NAME: string = 'FAVORITE'
  private static favTagId: string = ''
  /** favTagId 属于哪个服务器地址；切档案后不能复用 */
  private static favTagBaseUrl: string = ''
  /** 本次收藏操作是否自动创建了标签（供 UI 提示） */
  private static favTagJustCreated: boolean = false

  /** 上一次 setSceneFavorite / setScenesFavorite 是否自动创建了 FAVORITE 标签 */
  favoriteTagWasCreated(): boolean {
    return StashApi.favTagJustCreated
  }

  /** 切换服务器档案 / 改服务器配置时清掉跨服务器的静态缓存 */
  static clearServerCaches(): void {
    StashApi.idCache.clear()
    StashApi.favTagId = ''
    StashApi.favTagBaseUrl = ''
    StashApi.favTagJustCreated = false
  }

  /** 收藏标签状态（只读查询，不新建） */
  async favoriteTagStatus(): Promise<FavoriteTagStatus> {
    const st: FavoriteTagStatus = new FavoriteTagStatus()
    st.name = StashApi.FAVORITE_TAG_NAME
    const id: string = await this.favoriteTagId()
    st.id = id
    st.exists = id.length > 0
    return st
  }

  /**
   * 确保 FAVORITE 标签存在：没有就自动创建。
   * 只在「收藏」方向调用；取消收藏时标签本就不存在则直接视为未收藏。
   */
  async ensureFavoriteTag(): Promise<string> {
    StashApi.favTagJustCreated = false
    const existing: string = await this.favoriteTagId()
    if (existing.length > 0) {
      return existing
    }
    const m: string = 'mutation TagCreate($input: TagCreateInput!)' +
      ' { tagCreate(input: $input) { id name } }'
    const vars: string = '{"input":{"name":' + JSON.stringify(StashApi.FAVORITE_TAG_NAME) + '}}'
    const text: string = await this.query(m, vars, 20000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      throw new ApiException('创建收藏标签失败：服务端未返回结果')
    }
    const payload = (data as Record<string, Object>)['tagCreate']
    if (payload === undefined || payload === null) {
      throw new ApiException('创建收藏标签失败：服务端未返回标签')
    }
    const iv = (payload as Record<string, Object>)['id']
    const id: string = iv === undefined || iv === null ? '' : iv as string
    if (id.length === 0) {
      throw new ApiException('创建收藏标签失败：没有返回标签 ID')
    }
    StashApi.favTagId = id
    StashApi.favTagBaseUrl = this.baseUrl
    StashApi.favTagJustCreated = true
    return id
  }

  /** 收藏标签的 id；标签不存在时返回空串（不新建） */
  async favoriteTagId(): Promise<string> {
    if (StashApi.favTagId.length > 0 && StashApi.favTagBaseUrl === this.baseUrl) {
      return StashApi.favTagId
    }
    if (StashApi.favTagId.length > 0) {
      // 服务器档案已切换，旧服务器上的标签 id 不能复用
      StashApi.favTagId = ''
      StashApi.favTagBaseUrl = ''
    }
    const gq: string =
      'query($filter: FindFilterType!) { findTags(filter: $filter) { tags { id name } } }'
    const vars: string = '{"filter":{"page":1,"per_page":20,"q":' +
      JSON.stringify(StashApi.FAVORITE_TAG_NAME) + '}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const payload = (data as Record<string, Object>)['findTags']
    if (payload === undefined || payload === null) {
      return ''
    }
    const list = (payload as Record<string, Object>)['tags']
    if (list === undefined || list === null) {
      return ''
    }
    const arr = list as Record<string, Object>[]
    const want: string = StashApi.FAVORITE_TAG_NAME.toLowerCase()
    for (let i = 0; i < arr.length; i++) {
      const nv = arr[i]['name']
      if (nv === undefined || nv === null) {
        continue
      }
      if ((nv as string).toLowerCase() === want) {
        const iv = arr[i]['id']
        const found: string = iv === undefined || iv === null ? '' : iv as string
        if (found.length > 0) {
          StashApi.favTagId = found
          StashApi.favTagBaseUrl = this.baseUrl
        }
        return found
      }
    }
    return ''
  }

  /** 收藏的短片：带 FAVORITE 标签的那些 */
  async findFavoriteScenes(page: number, perPage: number,
    sort: string, direction: string): Promise<SceneDto[]> {
    const tagId: string = await this.favoriteTagId()
    if (tagId.length === 0) {
      return []
    }
    let gq: string = 'query($filter: FindFilterType!, $sf: SceneFilterType) {' +
      ' findScenes(filter: $filter, scene_filter: $sf) { count scenes {'
    gq = gq + ' id title date rating100 o_counter play_count organized paths { screenshot webp }'
    gq = gq + ' studio { id name } performers { id name } tags { id name }'
    gq = gq + ' files { height duration } captions { caption_type } updated_at custom_fields } } }'
    const filter: string = '{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction) + '}'
    const sf: string = '{"tags":{"value":[' + JSON.stringify(tagId) + '],"modifier":"INCLUDES_ALL"}}'
    const vars: string = '{"filter":' + filter + ',"sf":' + sf + '}'
    const text: string = await this.query(gq, vars, 20000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScenesEnvelope
    const data: FindScenesData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: ScenesPayload | undefined = data.findScenes
    if (payload === undefined || payload.scenes === undefined) {
      return []
    }
    return payload.scenes
  }

  /* 说明：收藏页已改为按 updated_at 真分页拉取（每页 24 条），
     不再需要一次性取回全量收藏短片的方法。 */

  /** 收藏时间的 ISO 串（local 带时区，和 Stash 自己的 updated_at 同格式） */
  private static nowIso(): string {
    const d = new Date()
    const off: number = -d.getTimezoneOffset()
    const sign: string = off >= 0 ? '+' : '-'
    const abs: number = Math.abs(off)
    const p = (n: number): string => n < 10 ? '0' + n.toString() : n.toString()
    return d.getFullYear().toString() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) +
      'T' + p(d.getHours()) + ':' + p(d.getMinutes()) + ':' + p(d.getSeconds()) +
      sign + p(Math.floor(abs / 60)) + ':' + p(abs % 60)
  }

  /** 收藏 / 取消收藏：给这条短片加 / 删 FAVORITE 标签，同时记下/清掉收藏时间 */
  async setSceneFavorite(sceneId: string, favorite: boolean): Promise<boolean> {
    StashApi.favTagJustCreated = false
    let tagId: string = await this.favoriteTagId()
    if (tagId.length === 0) {
      if (!favorite) {
        // 标签都没有，本来就不可能收藏过，直接算成功
        return true
      }
      // 新库首次收藏：自动建标签后继续，不让用户先去网页端建
      tagId = await this.ensureFavoriteTag()
    }
    const m: string = 'mutation BulkSceneUpdate($input: BulkSceneUpdateInput!)' +
      ' { bulkSceneUpdate(input: $input) { id } }'
    const cf: string = favorite ?
      '"custom_fields":{"partial":{"favorite_at":' + JSON.stringify(StashApi.nowIso()) + '}}' :
      '"custom_fields":{"remove":["favorite_at"]}'
    const input: string = '{"ids":[' + JSON.stringify(sceneId) + '],"tag_ids":{"ids":[' +
      JSON.stringify(tagId) + '],"mode":"' + (favorite ? 'ADD' : 'REMOVE') + '"},' + cf + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 30000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return false
    }
    const payload = (data as Record<string, Object>)['bulkSceneUpdate']
    return payload !== undefined && payload !== null
  }

  /** 批量收藏 / 取消收藏（多选时用） */
  async setScenesFavorite(sceneIds: string[], favorite: boolean): Promise<boolean> {
    StashApi.favTagJustCreated = false
    if (sceneIds.length === 0) {
      return true
    }
    let tagId: string = await this.favoriteTagId()
    if (tagId.length === 0) {
      if (!favorite) {
        return true
      }
      tagId = await this.ensureFavoriteTag()
    }
    let idArr: string = '['
    for (let i = 0; i < sceneIds.length; i++) {
      if (i > 0) {
        idArr = idArr + ','
      }
      idArr = idArr + JSON.stringify(sceneIds[i])
    }
    idArr = idArr + ']'
    const m: string = 'mutation BulkSceneUpdate($input: BulkSceneUpdateInput!)' +
      ' { bulkSceneUpdate(input: $input) { id } }'
    const cf: string = favorite ?
      '"custom_fields":{"partial":{"favorite_at":' + JSON.stringify(StashApi.nowIso()) + '}}' :
      '"custom_fields":{"remove":["favorite_at"]}'
    const input: string = '{"ids":' + idArr + ',"tag_ids":{"ids":[' +
      JSON.stringify(tagId) + '],"mode":"' + (favorite ? 'ADD' : 'REMOVE') + '"},' + cf + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 60000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时 data 可能仍存在，不能只看 data
    return this.mutationOk(text, 'bulkSceneUpdate')
  }

  async updatePerformerFavorite(id: string, favorite: boolean): Promise<boolean> {    const gq: string =
      'mutation PUpd($input: PerformerUpdateInput!) { performerUpdate(input: $input) { id favorite } }'
    const vars: string = '{"input":{"id":' + JSON.stringify(id) +
      ',"favorite":' + (favorite ? 'true' : 'false') + '}}'
    const text: string = await this.query(gq, vars, 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'performerUpdate')
  }

  /** 演员评分 */
  async updatePerformerRating(id: string, rating100: number): Promise<boolean> {
    const gq: string =
      'mutation PUpd($input: PerformerUpdateInput!) { performerUpdate(input: $input) { id rating100 } }'
    const vars: string = '{"input":{"id":' + JSON.stringify(id) +
      ',"rating100":' + rating100.toString() + '}}'
    const text: string = await this.query(gq, vars, 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'performerUpdate')
  }

  /** 工作室列表 */
  /**
   * 工作室列表（轻量版）：只取卡片要用的字段。
   * 带 tags / aliases / urls / 各种 count 的重查询在 60 条时要 2.5 秒，精简后 20 毫秒级。
   */
  async findStudiosLite(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC', q: string = ''): Promise<StudioDto[]> {
    const gq: string =
      'query FindStudios($filter: FindFilterType!) { findStudios(filter: $filter) { studios {' +
      ' id name image_path scene_count rating100 favorite details } } }'
    let vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction)
    if (q.length > 0) {
      vars = vars + ',"q":' + JSON.stringify(q)
    }
    vars = vars + '}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)['findStudios']
    if (payload === undefined || payload === null) {
      return []
    }
    const list = (payload as Record<string, Object>)['studios']
    if (list === undefined || list === null) {
      return []
    }
    return list as StudioDto[]
  }

  async findStudios(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC', q: string = ''): Promise<StudioDto[]> {
    const gq: string =
      'query FindStudios($filter: FindFilterType!) { findStudios(filter: $filter) { count studios {' +
      ' id name image_path rating100 scene_count details favorite aliases urls organized' +
      ' image_count gallery_count performer_count group_count o_counter tags { id name } } } }'
    let vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction)
    if (q.length > 0) {
      vars = vars + ',"q":' + JSON.stringify(q)
    }
    vars = vars + '}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as StudiosEnvelope
    const data: FindStudiosData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: StudiosPayload | undefined = data.findStudios
    if (payload === undefined || payload.studios === undefined) {
      return []
    }
    return payload.studios
  }

  /** 标签列表 */
  async findTags(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC', q: string = ''): Promise<TagDto[]> {
    const gq: string =
      'query FindTags($filter: FindFilterType!) { findTags(filter: $filter) { count tags {' +
      ' id name sort_name scene_count favorite aliases } } }'
    let vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction)
    if (q.length > 0) {
      vars = vars + ',"q":' + JSON.stringify(q)
    }
    vars = vars + '}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as TagsEnvelope
    const data: FindTagsData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: TagsPayload | undefined = data.findTags
    if (payload === undefined || payload.tags === undefined) {
      return []
    }
    return payload.tags
  }

  /** 集合列表 */
  async findGroups(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC', q: string = ''): Promise<TagDto[]> {
    const gq: string =
      'query FindGroups($filter: FindFilterType!) { findGroups(filter: $filter) { count groups { id name } } }'
    let vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction)
    if (q.length > 0) {
      vars = vars + ',"q":' + JSON.stringify(q)
    }
    vars = vars + '}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as GroupsEnvelope
    const data: FindGroupsData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: GroupsPayload | undefined = data.findGroups
    if (payload === undefined || payload.groups === undefined) {
      return []
    }
    return payload.groups
  }

  /** 集合列表（带封面 / 数量 / 日期 / 工作室，供列表页展示） */
  async findGroupsRich(page: number, perPage: number,
    sort: string = 'name', direction: string = 'ASC', q: string = ''): Promise<GroupDto[]> {
    const gq: string =
      'query FindGroups($filter: FindFilterType!) { findGroups(filter: $filter) { count groups {' +
      ' id name scene_count date front_image_path back_image_path rating100' +
      ' studio { id name } tags { id name } } } }'
    let vars: string =
      '{"filter":{"page":' + page.toString() + ',"per_page":' + perPage.toString() +
      ',"sort":' + JSON.stringify(sort) + ',"direction":' + JSON.stringify(direction)
    if (q.length > 0) {
      vars = vars + ',"q":' + JSON.stringify(q)
    }
    vars = vars + '}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    const out: GroupDto[] = []
    if (data === undefined || data === null) {
      return out
    }
    const payload = (data as Record<string, Object>)['findGroups']
    if (payload === undefined || payload === null) {
      return out
    }
    const list = (payload as Record<string, Object>)['groups']
    if (list === undefined || list === null) {
      return out
    }
    return list as GroupDto[]
  }

  /* ==================== 扩展：搜索 / 筛选 / 变更 / 任务 / 统计 / 刮削 ==================== */
  /** 短片列表（支持关键词搜索、排序、仅已整理） */
  async findScenesAdvanced(
    page: number, perPage: number, q: string, sort: string, direction: string, organizedOnly: boolean
  ): Promise<SceneDto[]> {
    let gq: string = 'query FindScenes($filter: FindFilterType!, $sf: SceneFilterType) { findScenes(filter: $filter, scene_filter: $sf) { count scenes {'
    gq = gq + ' id title date rating100 o_counter play_count organized paths { screenshot webp }'
    gq = gq + ' studio { id name } performers { id name } tags { id name }'
    gq = gq + ' files { height duration } captions { caption_type } } } }'

    let filter: string = '{"page":' + page.toString() + ',"per_page":' + perPage.toString()
    filter = filter + ',"sort":"' + sort + '","direction":"' + direction + '"'
    if (q.length > 0) {
      filter = filter + ',"q":' + JSON.stringify(q)
    }
    filter = filter + '}'

    let sf: string = '{}'
    if (organizedOnly) {
      sf = '{"organized":true}'
    }
    const vars: string = '{"filter":' + filter + ',"sf":' + sf + '}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as ScenesEnvelope
    const data: FindScenesData | undefined = env.data
    if (data === undefined) {
      return []
    }
    const payload: ScenesPayload | undefined = data.findScenes
    if (payload === undefined || payload.scenes === undefined) {
      return []
    }
    return payload.scenes
  }

  /** 短片列表（带自定义 scene_filter JSON） */
  async findScenesFiltered(
    page: number, perPage: number, q: string, sort: string, direction: string, sceneFilterJson: string
  ): Promise<SceneDto[]> {
    const p: ScenePage = await this.findScenesFilteredCounted(
      page, perPage, q, sort, direction, sceneFilterJson)
    return p.scenes
  }

  /** 同上，但把服务端返回的 count 一起带回来（列表用它显示总数 / 校验计数） */
  async findScenesFilteredCounted(
    page: number, perPage: number, q: string, sort: string, direction: string, sceneFilterJson: string
  ): Promise<ScenePage> {
    const out: ScenePage = new ScenePage()
    let gq: string = 'query FindScenes($filter: FindFilterType!, $sf: SceneFilterType) { findScenes(filter: $filter, scene_filter: $sf) { count scenes {'
    gq = gq + ' id title date rating100 o_counter play_count organized paths { screenshot webp }'
    gq = gq + ' studio { id name } performers { id name } tags { id name }'
    gq = gq + ' files { height duration } captions { caption_type } } } }'

    let filter: string = '{"page":' + page.toString() + ',"per_page":' + perPage.toString()
    filter = filter + ',"sort":"' + sort + '","direction":"' + direction + '"'
    if (q.length > 0) {
      filter = filter + ',"q":' + JSON.stringify(q)
    }
    filter = filter + '}'

    const sf: string = sceneFilterJson.length === 0 ? '{}' : sceneFilterJson
    const vars: string = '{"filter":' + filter + ',"sf":' + sf + '}'
    const text: string = await this.query(gq, vars, 20000)
    const env = JSON.parse(text) as ScenesEnvelope
    const data: FindScenesData | undefined = env.data
    if (data === undefined) {
      return out
    }
    const payload: ScenesPayload | undefined = data.findScenes
    if (payload === undefined || payload.scenes === undefined) {
      return out
    }
    out.scenes = payload.scenes
    out.count = payload.count === undefined ? 0 : payload.count
    return out
  }

  /**
   * 「待整理」分项计数：一次请求取回所有分项。
   * filter 片段来自 SceneHealth，和列表筛选同源，保证数字与列表一致。
   */
  async sceneHealthCounts(defs: SceneHealthDef[]): Promise<number[]> {
    const out: number[] = []
    if (defs.length === 0) {
      return out
    }
    let decls: string = '$f: FindFilterType!'
    let vars: string = '{"f":{"page":1,"per_page":1}'
    let body: string = ''
    for (let i = 0; i < defs.length; i++) {
      const idx: string = i.toString()
      decls = decls + ', $s' + idx + ': SceneFilterType!'
      vars = vars + ',"s' + idx + '":' + sceneHealthFilterJson(defs[i].key)
      if (i > 0) {
        body = body + ' '
      }
      body = body + 'c' + idx + ': findScenes(filter: $f, scene_filter: $s' + idx + ') { count }'
    }
    vars = vars + '}'
    const gq: string = 'query(' + decls + ') { ' + body + ' }'
    const text: string = await this.query(gq, vars, 20000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const dv = env['data']
    if (dv === undefined || dv === null) {
      throw new ApiException('读取待整理计数失败：服务端未返回结果')
    }
    const data = dv as Record<string, Object>
    for (let i = 0; i < defs.length; i++) {
      const node = data['c' + i.toString()]
      if (node === undefined || node === null) {
        out.push(0)
        continue
      }
      const cv = (node as Record<string, Object>)['count']
      out.push(cv === undefined || cv === null ? 0 : cv as number)
    }
    return out
  }

  /** 更新短片（评分 / 标题 / 简介 / 已整理） */
  /** 名字→ID 的会话级缓存，避免重复查询 */
  private static idCache: Map<string, string> = new Map<string, string>()

  /** 把可能为 null / undefined 的字段安全转成字符串（Stash 大量字段可空） */
  private static safeText(v: Object | undefined): string {
    if (v === undefined || v === null) {
      return ''
    }
    return v.toString()
  }
  async updateScene(
    id: string, rating100: number, organized: boolean, title: string, details: string,
    date: string = '', code: string = '', director: string = '', coverImage: string = ''
  ): Promise<boolean> {
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    // 先归一化：Stash 的标量字段可能返回 null
    const t: string = StashApi.safeText(title)
    const d: string = StashApi.safeText(details)
    const dt: string = StashApi.safeText(date)
    const cd: string = StashApi.safeText(code)
    const dr: string = StashApi.safeText(director)
    const cv: string = StashApi.safeText(coverImage)
    const rt: number = (rating100 === undefined || rating100 === null) ? 0 : rating100
    let input: string = '{"id":' + JSON.stringify(id) + ',"rating100":' + rt.toString()
    input = input + ',"organized":' + (organized ? 'true' : 'false')
    input = input + ',"title":' + JSON.stringify(t)
    input = input + ',"details":' + JSON.stringify(d)
    if (dt.length > 0) {
      input = input + ',"date":' + JSON.stringify(dt)
    }
    if (cd.length > 0) {
      input = input + ',"code":' + JSON.stringify(cd)
    }
    if (dr.length > 0) {
      input = input + ',"director":' + JSON.stringify(dr)
    }
    if (cv.length > 0) {
      input = input + ',"cover_image":' + JSON.stringify(cv)
    }
    input = input + '}'
    // 带封面时要下载 + 缩放 + 落盘，15s 不够
    const ms: number = cv.length > 0 ? 60000 : 15000
    const text: string = await this.query(m, '{"input":' + input + '}', ms)
    // GraphQL errors 必须抛出；sceneUpdate 为 null 也算失败（HTTP 200 不代表写成功）
    this.throwIfErrors(text)
    const env = JSON.parse(text) as SceneUpdateEnvelope
    const data: SceneUpdateData | undefined = env.data
    if (data === undefined || data === null) {
      return false
    }
    return data.sceneUpdate !== undefined && data.sceneUpdate !== null
  }




  /* ---------------- 选择器专用精简查询（只取 id + name） ---------------- */

  private async litePick(gq: string, key: string): Promise<StudioDto[]> {
    const vars: string = '{"filter":{"page":1,"per_page":500,"sort":"name","direction":"ASC"}}'
    const text: string = await this.query(gq, vars, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)[key]
    if (payload === undefined || payload === null) {
      return []
    }
    const arr = (payload as Record<string, Object>)['studios']
    if (arr === undefined || arr === null) {
      return []
    }
    return arr as StudioDto[]
  }

  async studiosLite(): Promise<StudioDto[]> {
    return this.litePick(
      'query($filter: FindFilterType!) { findStudios(filter: $filter) { studios { id name } } }',
      'findStudios')
  }

  async performersLite(): Promise<StudioDto[]> {
    return this.litePick(
      'query($filter: FindFilterType!) { findPerformers(filter: $filter) { studios: performers { id name } } }',
      'findPerformers')
  }

  async tagsLite(): Promise<StudioDto[]> {
    return this.litePick(
      'query($filter: FindFilterType!) { findTags(filter: $filter) { studios: tags { id name } } }',
      'findTags')
  }


  /** 从短片文件路径统计出含视频的文件夹（按数量降序） */
  async folderOptions(): Promise<FolderOption[]> {
    const gq: string =
      'query { findScenes(filter: {per_page: 600, sort: "created_at", direction: DESC}) {' +
      ' scenes { files { path } } } }'
    const text: string = await this.query(gq, '{}', 20000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const payload = (data as Record<string, Object>)['findScenes']
    if (payload === undefined || payload === null) {
      return []
    }
    const scenes = (payload as Record<string, Object>)['scenes']
    if (scenes === undefined || scenes === null) {
      return []
    }
    const arr = scenes as Record<string, Object>[]
    const map: Map<string, number> = new Map<string, number>()
    for (let i = 0; i < arr.length; i++) {
      const sc = arr[i]
      const files = sc['files']
      if (files === undefined || files === null) {
        continue
      }
      const fl = files as Record<string, Object>[]
      for (let k = 0; k < fl.length; k++) {
        const pv = fl[k]['path']
        if (pv === undefined || pv === null) {
          continue
        }
        const p: string = pv as string
        const idx: number = p.lastIndexOf('/')
        if (idx <= 0) {
          continue
        }
        const dir: string = p.substring(0, idx)
        const old: number | undefined = map.get(dir)
        map.set(dir, old === undefined ? 1 : old + 1)
      }
    }
    const out: FolderOption[] = []
    const keys: string[] = []
    map.forEach((v: number, k: string) => {
      keys.push(k)
    })
    for (let i = 0; i < keys.length; i++) {
      const cnt: number | undefined = map.get(keys[i])
      out.push(new FolderOption(keys[i], cnt === undefined ? 0 : cnt))
    }
    out.sort((a: FolderOption, b: FolderOption) => b.count - a.count)
    return out
  }


  /** 读取 Stash 已配置的媒体库路径（选择性扫描的候选目录） */
  async libraryPaths(): Promise<FolderOption[]> {
    const gq: string = 'query { configuration { general { stashes { path excludeVideo } } } }'
    const text: string = await this.query(gq, '{}', 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return []
    }
    const cfg = (data as Record<string, Object>)['configuration']
    if (cfg === undefined || cfg === null) {
      return []
    }
    const gen = (cfg as Record<string, Object>)['general']
    if (gen === undefined || gen === null) {
      return []
    }
    const stashes = (gen as Record<string, Object>)['stashes']
    if (stashes === undefined || stashes === null) {
      return []
    }
    const arr = stashes as Record<string, Object>[]
    const out: FolderOption[] = []
    for (let i = 0; i < arr.length; i++) {
      const pv = arr[i]['path']
      if (pv === undefined || pv === null) {
        continue
      }
      out.push(new FolderOption(pv as string, 0))
    }
    out.sort((a: FolderOption, b: FolderOption) => a.path < b.path ? -1 : 1)
    return out
  }

  /**
   * 把名字解析成 ID：先按名字精确查，查不到就新建。
   * kind: 'studio' | 'performer' | 'tag'
   */
  async resolveId(kind: string, name: string): Promise<string> {
    const n: string = name.trim()
    if (n.length === 0) {
      return ''
    }
    const cacheKey: string = kind + '|' + n.toLowerCase()
    const hit: string | undefined = StashApi.idCache.get(cacheKey)
    if (hit !== undefined) {
      return hit
    }
    let gq: string = ''
    let rootKey: string = ''
    let listKey: string = ''
    if (kind === 'studio') {
      gq = 'query($filter: FindFilterType!) { findStudios(filter: $filter) { studios { id name } } }'
      rootKey = 'findStudios'
      listKey = 'studios'
    } else if (kind === 'performer') {
      gq = 'query($filter: FindFilterType!) { findPerformers(filter: $filter) { performers { id name } } }'
      rootKey = 'findPerformers'
      listKey = 'performers'
    } else {
      gq = 'query($filter: FindFilterType!) { findTags(filter: $filter) { tags { id name } } }'
      rootKey = 'findTags'
      listKey = 'tags'
    }
    const vars: string = '{"filter":{"page":1,"per_page":20,"q":' + JSON.stringify(n) + '}}'
    try {
      const text: string = await this.query(gq, vars, 15000)
      const env = JSON.parse(text) as Record<string, Object>
      const data = env['data']
      if (data !== undefined && data !== null) {
        const root = (data as Record<string, Object>)[rootKey]
        if (root !== undefined && root !== null) {
          const list = (root as Record<string, Object>)[listKey]
          if (list !== undefined && list !== null) {
            const arr = list as Record<string, Object>[]
            const lower: string = n.toLowerCase()
            for (let i = 0; i < arr.length; i++) {
              const nv = arr[i]['name']
              if (nv === undefined || nv === null) {
                continue
              }
              if ((nv as string).toLowerCase() === lower) {
                const iv = arr[i]['id']
                const found: string = iv === undefined || iv === null ? '' : (iv as string)
                if (found.length > 0) {
                  StashApi.idCache.set(cacheKey, found)
                }
                return found
              }
            }
          }
        }
      }
    } catch (e) {
      // 查询失败就走新建
    }
    try {
      if (kind === 'studio') {
        return await this.createStudio(n)
      }
      if (kind === 'performer') {
        return await this.createPerformer(n)
      }
      return await this.createTag(n)
    } catch (e) {
      return ''
    }
  }
  /** 清理缺失文件（metadataClean），dryRun=true 只预演不删除 */
  async cleanLibrary(paths: string[] = [], dryRun: boolean = false): Promise<boolean> {
    const m: string = 'mutation($input: CleanMetadataInput!) { metadataClean(input: $input) }'
    let input: string = '{"dryRun":' + (dryRun ? 'true' : 'false')
    input = input + ',"ignoreZipFileContents":false'
    if (paths.length > 0) {
      input = input + ',"paths":' + JSON.stringify(paths)
    }
    input = input + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 30000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return false
    }
    const v = (data as Record<string, Object>)['metadataClean']
    return v !== undefined && v !== null
  }
  /** 扫描媒体库（Stash metadataScan），返回是否提交成功 */
  async scanLibrary(rescan: boolean = false, paths: string[] = []): Promise<boolean> {
    const m: string =
      'mutation($input: ScanMetadataInput!) { metadataScan(input: $input) }'
    let input: string = '{"rescan":' + (rescan ? 'true' : 'false')
    input = input + ',"scanGenerateCovers":true,"scanGeneratePreviews":false'
    input = input + ',"scanGenerateImagePreviews":false,"scanGenerateSprites":true'
    input = input + ',"scanGeneratePhashes":true,"scanGenerateThumbnails":true'
    input = input + ',"scanGenerateClipPreviews":false'
    if (paths.length > 0) {
      input = input + ',"paths":' + JSON.stringify(paths)
    }
    input = input + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 20000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return false
    }
    const v = (data as Record<string, Object>)['metadataScan']
    return v !== undefined && v !== null
  }
  /** 新建工作室，返回 id（失败返回空串） */
  async createStudio(name: string): Promise<string> {
    const m: string = 'mutation($i: StudioCreateInput!) { studioCreate(input: $i) { id } }'
    const v: string = '{"i":{"name":' + JSON.stringify(name) + '}}'
    const text: string = await this.query(m, v, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const created = (data as Record<string, Object>)['studioCreate']
    if (created === undefined || created === null) {
      return ''
    }
    const idv = (created as Record<string, Object>)['id']
    return idv === undefined || idv === null ? '' : idv as string
  }

  /** 新建演员，返回 id */
  async createPerformer(name: string): Promise<string> {
    const m: string = 'mutation($i: PerformerCreateInput!) { performerCreate(input: $i) { id } }'
    const v: string = '{"i":{"name":' + JSON.stringify(name) + '}}'
    const text: string = await this.query(m, v, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const created = (data as Record<string, Object>)['performerCreate']
    if (created === undefined || created === null) {
      return ''
    }
    const idv = (created as Record<string, Object>)['id']
    return idv === undefined || idv === null ? '' : idv as string
  }

  /** 新建标签，返回 id */
  async createTag(name: string): Promise<string> {
    const m: string = 'mutation($i: TagCreateInput!) { tagCreate(input: $i) { id } }'
    const v: string = '{"i":{"name":' + JSON.stringify(name) + '}}'
    const text: string = await this.query(m, v, 15000)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const created = (data as Record<string, Object>)['tagCreate']
    if (created === undefined || created === null) {
      return ''
    }
    const idv = (created as Record<string, Object>)['id']
    return idv === undefined || idv === null ? '' : idv as string
  }
  /* ==================== 元数据编辑（演员 / 标签 / 工作室 / 集合） ==================== */

  /** 解析写操作返回：GraphQL errors 抛 ApiException（带服务端原因），其余按布尔判断 */
  private mutationOk(text: string, key: string): boolean {
    const env = JSON.parse(text) as Record<string, Object>
    const errs = env['errors']
    if (errs !== undefined && errs !== null) {
      const arr = errs as Record<string, Object>[]
      if (arr.length > 0) {
        const mv = arr[0]['message']
        const msg: string = mv === undefined || mv === null ? '写入失败' : mv as string
        throw new ApiException(msg)
      }
    }
    const data = env['data']
    if (data === undefined || data === null) {
      return false
    }
    const v = (data as Record<string, Object>)[key]
    return v !== undefined && v !== null
  }

  /** 解析新建类返回的 id；失败抛 ApiException */
  private mutationId(text: string, key: string): string {
    const env = JSON.parse(text) as Record<string, Object>
    const errs = env['errors']
    if (errs !== undefined && errs !== null) {
      const arr = errs as Record<string, Object>[]
      if (arr.length > 0) {
        const mv = arr[0]['message']
        const msg: string = mv === undefined || mv === null ? '写入失败' : mv as string
        throw new ApiException(msg)
      }
    }
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const created = (data as Record<string, Object>)[key]
    if (created === undefined || created === null) {
      return ''
    }
    const idv = (created as Record<string, Object>)['id']
    return idv === undefined || idv === null ? '' : idv as string
  }

  private static hostOf(url: string): string {
    const s: number = url.indexOf('://')
    if (s < 0) {
      return ''
    }
    const rest: string = url.substring(s + 3)
    const slash: number = rest.indexOf('/')
    const cut: string = slash < 0 ? rest : rest.substring(0, slash)
    const port: number = cut.indexOf(':')
    return port < 0 ? cut : cut.substring(0, port)
  }

  /**
   * 下载图片转成 base64 data URL；失败返回空串。
   *
   * Stash 的 image / cover_image 也接受直链（服务端去拉源站），但源站的防盗链、
   * UA 校验会让它悄悄失败且没有错误返回，所以这里由客户端取字节流。
   * ApiKey 只发给本机 Stash，避免外站请求带着密钥出去。
   */
  async fetchImageAsBase64(ref: string): Promise<string> {
    if (ref.startsWith('data:')) {
      return ref
    }
    let url: string = ref
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      const bs: string = StashApi.normalizeBase(this.baseUrl)
      if (bs.length === 0) {
        return ''
      }
      url = bs + (url.startsWith('/') ? url : '/' + url)
    }
    const hd: Record<string, string> = {}
    if (this.apiKey.length > 0 && StashApi.hostOf(url) === StashApi.hostOf(StashApi.normalizeBase(this.baseUrl))) {
      hd['ApiKey'] = this.apiKey
    }
    const req = http.createHttp()
    try {
      const sec: number = this.timeoutOverrideSec > 0
        ? this.timeoutOverrideSec
        : AppSettings.instance.requestTimeoutSec
      const readMs: number = sec > 0 ? Math.max(sec * 1000, 30000) : 30000
      const remoteValidation: http.RemoteValidation = this.tlsVerifyEnabled() ? 'system' : 'skip'
      const resp: http.HttpResponse = await req.request(url, {
        method: http.RequestMethod.GET,
        header: hd,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 15000,
        readTimeout: readMs,
        remoteValidation: remoteValidation
      })
      if (resp.responseCode < 200 || resp.responseCode > 299) {
        return ''
      }
      const buf: ArrayBuffer = resp.result as ArrayBuffer
      if (buf === undefined || buf === null || buf.byteLength === 0) {
        return ''
      }
      // 大图转 base64 会膨胀约 33%，再叠进 GraphQL body 容易顶满 60s 超时甚至 OOM：
      // 超过 8MB 就不转，返回空串让调用方降级成直链（由服务端去下载）
      if (buf.byteLength > 8 * 1024 * 1024) {
        console.warn('[StashApi] image too large for base64: ' + buf.byteLength.toString())
        return ''
      }
      const hs: Record<string, string> = resp.header as Record<string, string>
      const up: string | undefined = hs['Content-Type']
      const lo: string | undefined = hs['content-type']
      let raw: string = ''
      if (up !== undefined && up !== null) {
        raw = up
      } else if (lo !== undefined && lo !== null) {
        raw = lo
      }
      raw = raw.toLowerCase()
      const semi: number = raw.indexOf(';')
      const declared: string = semi < 0 ? raw : raw.substring(0, semi)
      const mime: string = declared.indexOf('image/') === 0 ? declared : 'image/jpeg'
      const b64: string = new util.Base64Helper().encodeToStringSync(new Uint8Array(buf))
      return 'data:' + mime + ';base64,' + b64
    } catch (e) {
      console.warn('[StashApi] image fetch failed: ' + (e as BusinessError).message)
      return ''
    } finally {
      req.destroy()
    }
  }

  /** 更新演员（整表写回，空串清空字段；别名 / URL 传空数组即清空） */
  async updatePerformer(id: string, u: PerformerUpdate): Promise<boolean> {
    const m: string =
      'mutation($i: PerformerUpdateInput!) { performerUpdate(input: $i) { id } }'
    let i: string = '{"id":' + JSON.stringify(id)
    i = i + ',"name":' + JSON.stringify(u.name)
    i = i + ',"disambiguation":' + JSON.stringify(u.disambiguation)
    i = i + ',"alias_list":' + JSON.stringify(u.aliases)
    i = i + ',"urls":' + JSON.stringify(u.urls)
    if (u.gender.length > 0) {
      i = i + ',"gender":' + JSON.stringify(u.gender)
    }
    i = i + ',"birthdate":' + JSON.stringify(u.birthdate)
    i = i + ',"death_date":' + JSON.stringify(u.death_date)
    i = i + ',"country":' + JSON.stringify(u.country)
    i = i + ',"ethnicity":' + JSON.stringify(u.ethnicity)
    i = i + ',"hair_color":' + JSON.stringify(u.hair_color)
    i = i + ',"eye_color":' + JSON.stringify(u.eye_color)
    i = i + ',"height_cm":' + Math.round(u.height_cm).toString()
    i = i + ',"weight":' + Math.round(u.weight).toString()
    i = i + ',"measurements":' + JSON.stringify(u.measurements)
    i = i + ',"fake_tits":' + JSON.stringify(u.fake_tits)
    i = i + ',"tattoos":' + JSON.stringify(u.tattoos)
    i = i + ',"piercings":' + JSON.stringify(u.piercings)
    i = i + ',"career_start":' + JSON.stringify(u.career_start)
    i = i + ',"career_end":' + JSON.stringify(u.career_end)
    i = i + ',"details":' + JSON.stringify(u.details)
    // 封面 / 标签：只在明确给了内容时才发，避免把原有资料清空
    if (u.image.length > 0) {
      i = i + ',"image":' + JSON.stringify(u.image)
    }
    if (u.tag_ids.length > 0) {
      i = i + ',"tag_ids":' + JSON.stringify(u.tag_ids)
    }
    i = i + '}'
    // 带头像时要下载 + 缩放 + 落盘，20s 不够
    const ms: number = u.image.length > 0 ? 60000 : 20000
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', ms), 'performerUpdate')
  }

  /** 合并演员：sourceIds 全部并入 destinationId，返回是否成功 */
  async mergePerformers(sourceIds: string[], destinationId: string): Promise<boolean> {
    if (sourceIds.length === 0 || destinationId.length === 0) {
      return false
    }
    const m: string =
      'mutation($i: PerformerMergeInput!) { performerMerge(input: $i) { id } }'
    const i: string = '{"source":' + JSON.stringify(sourceIds) +
      ',"destination":' + JSON.stringify(destinationId) + '}'
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', 30000), 'performerMerge')
  }

  /** 更新标签（整表写回）；setParents=true 时才覆盖父标签 */
  async updateTag(id: string, u: TagUpdate): Promise<boolean> {
    const m: string = 'mutation($i: TagUpdateInput!) { tagUpdate(input: $i) { id } }'
    let i: string = '{"id":' + JSON.stringify(id)
    i = i + ',"name":' + JSON.stringify(u.name)
    i = i + ',"sort_name":' + JSON.stringify(u.sort_name)
    i = i + ',"description":' + JSON.stringify(u.description)
    i = i + ',"aliases":' + JSON.stringify(u.aliases)
    i = i + ',"favorite":' + (u.favorite ? 'true' : 'false')
    if (u.setParents) {
      i = i + ',"parent_ids":' + JSON.stringify(u.parentIds)
    }
    i = i + '}'
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', 20000), 'tagUpdate')
  }

  /** 合并标签：sourceIds 并入 destinationId */
  async mergeTags(sourceIds: string[], destinationId: string): Promise<boolean> {
    if (sourceIds.length === 0 || destinationId.length === 0) {
      return false
    }
    const m: string = 'mutation($i: TagsMergeInput!) { tagsMerge(input: $i) { id } }'
    const i: string = '{"source":' + JSON.stringify(sourceIds) +
      ',"destination":' + JSON.stringify(destinationId) + '}'
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', 30000), 'tagsMerge')
  }

  /** 更新工作室（整表写回）；setParent=true 时才覆盖父工作室 */
  async updateStudio(id: string, u: StudioUpdate): Promise<boolean> {
    const m: string = 'mutation($i: StudioUpdateInput!) { studioUpdate(input: $i) { id } }'
    let i: string = '{"id":' + JSON.stringify(id)
    i = i + ',"name":' + JSON.stringify(u.name)
    i = i + ',"aliases":' + JSON.stringify(u.aliases)
    i = i + ',"urls":' + JSON.stringify(u.urls)
    i = i + ',"details":' + JSON.stringify(u.details)
    i = i + ',"favorite":' + (u.favorite ? 'true' : 'false')
    i = i + ',"rating100":' + Math.round(u.rating100).toString()
    i = i + ',"organized":' + (u.organized ? 'true' : 'false')
    if (u.setParent) {
      i = i + ',"parent_id":' +
        (u.parentId.length > 0 ? JSON.stringify(u.parentId) : 'null')
    }
    i = i + '}'
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', 20000), 'studioUpdate')
  }

  /** 新建集合（Group），返回 id */
  async createGroup(name: string): Promise<string> {
    const m: string = 'mutation($i: GroupCreateInput!) { groupCreate(input: $i) { id } }'
    const i: string = '{"name":' + JSON.stringify(name) + '}'
    return this.mutationId(await this.query(m, '{"i":' + i + '}', 20000), 'groupCreate')
  }

  /** 更新集合（整表写回）；setStudio / setTags=true 时才覆盖关联 */
  async updateGroup(id: string, u: GroupUpdate): Promise<boolean> {
    const m: string = 'mutation($i: GroupUpdateInput!) { groupUpdate(input: $i) { id } }'
    let i: string = '{"id":' + JSON.stringify(id)
    i = i + ',"name":' + JSON.stringify(u.name)
    i = i + ',"aliases":' + JSON.stringify(u.aliases)
    i = i + ',"date":' + JSON.stringify(u.date)
    i = i + ',"duration":' + Math.round(u.duration).toString()
    i = i + ',"rating100":' + Math.round(u.rating100).toString()
    i = i + ',"director":' + JSON.stringify(u.director)
    i = i + ',"synopsis":' + JSON.stringify(u.synopsis)
    i = i + ',"urls":' + JSON.stringify(u.urls)
    if (u.setStudio) {
      i = i + ',"studio_id":' +
        (u.studioId.length > 0 ? JSON.stringify(u.studioId) : 'null')
    }
    if (u.setTags) {
      i = i + ',"tag_ids":' + JSON.stringify(u.tagIds)
    }
    i = i + '}'
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', 20000), 'groupUpdate')
  }

  /** 删除集合 */
  async destroyGroup(id: string): Promise<boolean> {
    const m: string = 'mutation($i: GroupDestroyInput!) { groupDestroy(input: $i) }'
    const i: string = '{"id":' + JSON.stringify(id) + '}'
    return this.mutationOk(await this.query(m, '{"i":' + i + '}', 20000), 'groupDestroy')
  }

  /**
   * 更新短片的关联（工作室 / 演员 / 标签 / URL）。
   * 数组是完整目标集合：空数组会清空对应关联；工作室由 clearStudio 决定是否清空。
   */
  async updateSceneMeta(
    id: string, studioId: string, performerIds: string[], tagIds: string[],
    clearStudio: boolean = false, urls: string[] = []
  ): Promise<boolean> {
    const m: string =
      'mutation UpdateScene($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const sid: string = StashApi.safeText(studioId)
    let input: string = '{"id":' + JSON.stringify(id)
    if (sid.length > 0) {
      input = input + ',"studio_id":' + JSON.stringify(sid)
    } else if (clearStudio) {
      input = input + ',"studio_id":null'
    }
    input = input + ',"urls":' + JSON.stringify(urls)
    input = input + ',"performer_ids":' + JSON.stringify(performerIds)
    input = input + ',"tag_ids":' + JSON.stringify(tagIds)
    input = input + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as SceneUpdateEnvelope
    const data: SceneUpdateData | undefined = env.data
    if (data === undefined) {
      return false
    }
    return data.sceneUpdate !== undefined
  }
  /** 设置短片的主文件：primary_file_id 生效后 files[0] 变成该文件 */
  async setPrimaryFile(sceneId: string, fileId: string): Promise<boolean> {
    const m: string =
      'mutation SetPrimaryFile($input: SceneUpdateInput!) { sceneUpdate(input: $input) { id } }'
    const input: string = '{"id":' + JSON.stringify(sceneId) +
      ',"primary_file_id":' + JSON.stringify(fileId) + '}'
    const text: string = await this.query(m, '{"input":' + input + '}', 15000)
    // GraphQL errors 必须抛出；sceneUpdate 为 null 也算失败
    this.throwIfErrors(text)
    const env = JSON.parse(text) as SceneUpdateEnvelope
    const data: SceneUpdateData | undefined = env.data
    if (data === undefined || data === null) {
      return false
    }
    return data.sceneUpdate !== undefined && data.sceneUpdate !== null
  }
  /** 已安装的刮削器包 */
  async installedScraperPackages(): Promise<PackageDto[]> {
    const gq: string = 'query { installedPackages(type: Scraper) { package_id name version sourceURL } }'
    const text: string = await this.query(gq, '{}', 20000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as InstalledPackagesEnvelope
    const data: InstalledPackagesData | undefined | null = env.data
    if (data === undefined || data === null || data.installedPackages === undefined || data.installedPackages === null) {
      return []
    }
    return data.installedPackages
  }

  /** 索引里可安装的刮削器包；source 是索引 index.yml 的地址 */
  async availableScraperPackages(source: string): Promise<PackageDto[]> {
    const gq: string = 'query { availablePackages(type: Scraper, source: ' +
      JSON.stringify(source) + ') { package_id name version sourceURL date } }'
    const text: string = await this.query(gq, '{}', 90000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as AvailablePackagesEnvelope
    const data: AvailablePackagesData | undefined | null = env.data
    if (data === undefined || data === null || data.availablePackages === undefined || data.availablePackages === null) {
      return []
    }
    return data.availablePackages
  }

  /** 拼 install/uninstall/update 的 packages 参数 */
  private static packageSpecs(ids: string[], source: string): string {
    let out: string = '['
    for (let i = 0; i < ids.length; i++) {
      if (i > 0) {
        out = out + ','
      }
      out = out + '{id:' + JSON.stringify(ids[i]) +
        ',sourceURL:' + JSON.stringify(source) + '}'
    }
    return out + ']'
  }

  private async packageMutation(op: string, ids: string[], source: string): Promise<string> {
    if (ids.length === 0) {
      return ''
    }
    const gq: string = 'mutation { ' + op + '(type: Scraper, packages: ' +
      StashApi.packageSpecs(ids, source) + ') }'
    const text: string = await this.query(gq, '{}', 180000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as PackageMutationEnvelope
    const data: PackageMutationData | undefined = env.data
    if (data === undefined) {
      return ''
    }
    let r: string | undefined = undefined
    if (op === 'installPackages') {
      r = data.installPackages
    } else if (op === 'uninstallPackages') {
      r = data.uninstallPackages
    } else if (op === 'updatePackages') {
      r = data.updatePackages
    }
    return (r === undefined || r === null) ? '' : r
  }

  /** 安装刮削器包，返回受影响的刮削器数量（空串＝失败） */
  async installScraperPackages(ids: string[], source: string): Promise<string> {
    return await this.packageMutation('installPackages', ids, source)
  }

  /** 卸载刮削器包 */
  async uninstallScraperPackages(ids: string[], source: string): Promise<string> {
    return await this.packageMutation('uninstallPackages', ids, source)
  }

  /** 更新刮削器包 */
  async updateScraperPackages(ids: string[], source: string): Promise<string> {
    return await this.packageMutation('updatePackages', ids, source)
  }

  /** 标记已看一次，返回最新次数 */
  async markScenePlayed(id: string): Promise<number> {
    const m: string = 'mutation SceneAddPlay($id: ID!) { sceneAddPlay(id: $id) { count } }'
    const text: string = await this.query(m, '{"id":' + JSON.stringify(id) + '}', 15000)
    const env = JSON.parse(text) as SceneAddPlayEnvelope
    const data: SceneAddPlayData | undefined = env.data
    if (data === undefined || data.sceneAddPlay === undefined) {
      return 0
    }
    const c: number | undefined = data.sceneAddPlay.count
    return c === undefined ? 0 : c
  }

  /** 清零已看次数 */
  async resetScenePlayCount(id: string): Promise<boolean> {
    const m: string = 'mutation SceneResetPlayCount($id: ID!) { sceneResetPlayCount(id: $id) }'
    const text: string = await this.query(m, '{"id":' + JSON.stringify(id) + '}', 15000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'sceneResetPlayCount')
  }

  /** 任务队列；队列空时服务端返回 jobQueue: null（不是空数组），统一按空数组处理 */
  async jobQueue(): Promise<JobDto[]> {
    const gq: string = 'query { jobQueue { id status description subTasks } }'
    const text: string = await this.query(gq, '{}', 15000)
    const r: JobQueueParseResult = GraphQlParse.jobQueue(text)
    if (r.errorText.length > 0) {
      // 服务端返回的文本按原文抛出（不翻译，避免与中文 key 撞车被误译）；
      // 只有我们自己写的固定文案才查 L10n。
      throw new ApiException(StashApi.fixedText(r.errorText))
    }
    return r.jobs
  }

  /** 只有我们自己写的固定文案才翻译；服务端文本原样返回 */
  private static fixedText(msg: string): string {
    if (msg === L10N_KEY_GRAPHQL_PARSE_ERROR) {
      return L10n.translate(L10N_KEY_GRAPHQL_PARSE_ERROR)
    }
    if (msg === L10N_KEY_GRAPHQL_ERROR_FALLBACK) {
      return L10n.translate(L10N_KEY_GRAPHQL_ERROR_FALLBACK)
    }
    return msg
  }

  /** 媒体库统计 */
  async stats(): Promise<StatsDto | null> {
    const gq: string =
      'query { stats { scene_count scenes_size scenes_duration image_count images_size' +
      ' gallery_count performer_count studio_count group_count tag_count' +
      ' total_o_count total_play_duration total_play_count scenes_played } }'
    const text: string = await this.query(gq, '{}', 20000)
    const env = JSON.parse(text) as StatsEnvelope
    const data: StatsData | undefined | null = env.data
    if (data === undefined || data === null || data.stats === undefined || data.stats === null) {
      return null
    }
    return data.stats
  }

  /** 已安装插件 */
  async plugins(): Promise<PluginDto[]> {
    const gq: string =
      'query { plugins { id name description version enabled } }'
    const text: string = await this.query(gq, '{}', 15000)
    const env = JSON.parse(text) as PluginsEnvelope
    const data: PluginsData | undefined | null = env.data
    if (data === undefined || data === null || data.plugins === undefined || data.plugins === null) {
      return []
    }
    return data.plugins
  }

  /** 刮削器列表（0.31.1 为 listScrapers(types: [SCENE])，带每个刮削器支持的刮削方式） */
  async scrapers(): Promise<ScraperDto[]> {
    const gq: string =
      'query { listScrapers(types: [SCENE]) { id name scene { supported_scrapes urls } } }'
    const text: string = await this.query(gq, '{}', 15000)
    const env = JSON.parse(text) as ScrapersEnvelope
    const data: ScrapersData | undefined = env.data
    if (data === undefined || data === null || data.listScrapers === undefined || data.listScrapers === null) {
      return []
    }
    return data.listScrapers
  }

  /** 按名称刮削短片（scrapeSingleScene）；站点只支持 URL 时抛 ApiException（带服务端原文） */
  async scrapeSceneByName(name: string, scraperId: string): Promise<ScrapedSceneDto | null> {
    const gq: string =
      'query ScrapeSingle($source: ScraperSourceInput!, $input: ScrapeSingleSceneInput!) {' +
      ' scrapeSingleScene(source: $source, input: $input) {' +
      ' title code director date details urls image studio { name } performers { name } tags { name } } }'
    const source: string = '{"scraper_id":' + JSON.stringify(scraperId) + '}'
    const input: string = '{"query":' + JSON.stringify(name) + '}'
    const vars: string = '{"source":' + source + ',"input":' + input + '}'
    const text: string = await this.query(gq, vars, 60000)
    // 服务端把「这个刮削器不支持按名称刮」这类错误放在 errors 里、data 为 null，
    // 不抛出来就会变成一句看不懂的空值异常 —— 直接透出服务端原文，由页面翻译成人话。
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapeSingleEnvelope
    const data: ScrapeSingleData | null | undefined = env.data
    if (data === undefined || data === null) {
      return null
    }
    const arr: ScrapedSceneDto[] | undefined = data.scrapeSingleScene
    if (arr === undefined || arr === null || arr.length === 0) {
      return null
    }
    return arr[0]
  }

  /**
   * 按 fragment 刮削指定短片（scrapeSingleScene + scene_id）。
   * 与按名称的区别：fragment 不需要刮削器声明 NAME，CosplayDoga 这类只有 FRAGMENT 的站也能用；
   * 而且 Stash 会把这条短片的 title / code / url / 文件名一起交给刮削器，命中率更高。
   */
  async scrapeSceneByFragment(sceneId: string, scraperId: string,
    hint: string = ''): Promise<ScrapedSceneDto | null> {
    const gq: string =
      'query ScrapeSingle($source: ScraperSourceInput!, $input: ScrapeSingleSceneInput!) {' +
      ' scrapeSingleScene(source: $source, input: $input) {' +
      ' title code director date details urls image studio { name } performers { name } tags { name } } }'
    const source: string = '{"scraper_id":' + JSON.stringify(scraperId) + '}'
    let input: string = '{"scene_id":' + JSON.stringify(sceneId)
    const h: string = hint.trim()
    if (h.length > 0) {
      // 用户手填的标题也一并给过去，刮削器可优先用它
      input = input + ',"scene_input":{"title":' + JSON.stringify(h) + '}'
    }
    input = input + '}'
    const vars: string = '{"source":' + source + ',"input":' + input + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapeSingleEnvelope
    const data: ScrapeSingleData | null | undefined = env.data
    if (data === undefined || data === null) {
      return null
    }
    const arr: ScrapedSceneDto[] | undefined = data.scrapeSingleScene
    if (arr === undefined || arr === null || arr.length === 0) {
      return null
    }
    return arr[0]
  }

  /**
   * 用 stash-box 源按 fragment 刮削指定短片，返回全部候选（不自动写回，由用户挑选）。
   * 与 scrapeSceneByFragment 的区别：这里返回整个数组而不是只取第一条。
   * 空数组表示「没有找到候选」。
   */
  async scrapeSceneByStashBox(sceneId: string, endpoint: string): Promise<ScrapedSceneDto[]> {
    const gq: string =
      'query ScrapeSingle($source: ScraperSourceInput!, $input: ScrapeSingleSceneInput!) {' +
      ' scrapeSingleScene(source: $source, input: $input) {' +
      ' title code director date details urls image studio { name } performers { name } tags { name } } }'
    const source: string = '{"stash_box_endpoint":' + JSON.stringify(endpoint) + '}'
    const input: string = '{"scene_id":' + JSON.stringify(sceneId) + '}'
    const vars: string = '{"source":' + source + ',"input":' + input + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapeSingleEnvelope
    const data: ScrapeSingleData | null | undefined = env.data
    if (data === undefined || data === null) {
      return []
    }
    const arr: ScrapedSceneDto[] | undefined = data.scrapeSingleScene
    if (arr === undefined || arr === null) {
      return []
    }
    return arr
  }

  /** 按 URL 刮削短片（scrapeSceneURL，返回单个） */
  async scrapeSceneURL(url: string): Promise<ScrapedSceneDto | null> {
    const gq: string =
      'query ScrapeUrl($url: String!) { scrapeSceneURL(url: $url) {' +
      ' title code director date details urls image studio { name } performers { name } tags { name } } }'
    const vars: string = '{"url":' + JSON.stringify(url) + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapeSceneEnvelope
    const data: ScrapeSceneData | null | undefined = env.data
    if (data === undefined || data === null) {
      return null
    }
    const one: ScrapedSceneDto | undefined = data.scrapeSceneURL
    if (one === undefined || one === null) {
      return null
    }
    return one
  }

  /**
   * 演员刮削器列表（listScrapers(types: [PERFORMER])）。
   * 实测服务端 0.31.1 支持 PERFORMER 类型，每个刮削器带 performer.supported_scrapes。
   */
  async performerScrapers(): Promise<ScraperDto[]> {
    const gq: string =
      'query { listScrapers(types: [PERFORMER]) { id name performer { supported_scrapes urls } } }'
    const text: string = await this.query(gq, '{}', 15000)
    const env = JSON.parse(text) as ScrapersEnvelope
    const data: ScrapersData | undefined = env.data
    if (data === undefined || data === null || data.listScrapers === undefined || data.listScrapers === null) {
      return []
    }
    return data.listScrapers
  }

  /**
   * 按名称刮削演员（scrapeSinglePerformer）。
   * 输入类型是 ScrapeSinglePerformerInput，字段 query（关键词）/ performer_id / performer_input。
   * 返回 ScrapedPerformer[]，取第一条。
   */
  async scrapePerformerByName(name: string, scraperId: string): Promise<ScrapedPerformerDto | null> {
    const gq: string =
      'query ScrapeSingle($source: ScraperSourceInput!, $input: ScrapeSinglePerformerInput!) {' +
      ' scrapeSinglePerformer(source: $source, input: $input) {' +
      ' name disambiguation gender birthdate death_date country ethnicity eye_color hair_color' +
      ' height weight measurements fake_tits tattoos piercings career_start career_end details' +
      ' aliases tags { name } images urls remote_site_id } }'
    const source: string = '{"scraper_id":' + JSON.stringify(scraperId) + '}'
    const input: string = '{"query":' + JSON.stringify(name) + '}'
    const vars: string = '{"source":' + source + ',"input":' + input + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapeSinglePerformerEnvelope
    const data: ScrapeSinglePerformerData | null | undefined = env.data
    if (data === undefined || data === null) {
      return null
    }
    const arr: ScrapedPerformerDto[] | undefined = data.scrapeSinglePerformer
    if (arr === undefined || arr === null || arr.length === 0) {
      return null
    }
    return arr[0]
  }

  /**
   * 用 stash-box 源识别演员（按名字查）。
   *
   * 0.31.1 没有 queryStashBoxPerformer，但 ScraperSourceInput 支持 stash_box_endpoint，
   * 所以把 stash-box 当成「演员刮削器」用 scrapeSinglePerformer 就能拿到
   * StashDB / PMV Stash / ThePornDB 的演员资料（实测三者都通）。
   */
  async scrapePerformerByStashBox(name: string, endpoint: string): Promise<ScrapedPerformerDto | null> {
    const gq: string =
      'query ScrapeSingle($source: ScraperSourceInput!, $input: ScrapeSinglePerformerInput!) {' +
      ' scrapeSinglePerformer(source: $source, input: $input) {' +
      ' name disambiguation gender birthdate death_date country ethnicity eye_color hair_color' +
      ' height weight measurements fake_tits tattoos piercings career_start career_end details' +
      ' aliases tags { name } images urls remote_site_id } }'
    const source: string = '{"stash_box_endpoint":' + JSON.stringify(endpoint) + '}'
    const input: string = '{"query":' + JSON.stringify(name) + '}'
    const vars: string = '{"source":' + source + ',"input":' + input + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapeSinglePerformerEnvelope
    const data: ScrapeSinglePerformerData | null | undefined = env.data
    if (data === undefined || data === null) {
      return null
    }
    const arr: ScrapedPerformerDto[] | undefined = data.scrapeSinglePerformer
    if (arr === undefined || arr === null || arr.length === 0) {
      return null
    }
    return arr[0]
  }

  /** 按 URL 刮削演员（scrapePerformerURL，服务端按链接自动选站） */
  async scrapePerformerURL(url: string): Promise<ScrapedPerformerDto | null> {
    const gq: string =
      'query ScrapeUrl($url: String!) { scrapePerformerURL(url: $url) {' +
      ' name disambiguation gender birthdate death_date country ethnicity eye_color hair_color' +
      ' height weight measurements fake_tits tattoos piercings career_start career_end details' +
      ' aliases tags { name } images urls remote_site_id } }'
    const vars: string = '{"url":' + JSON.stringify(url) + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as ScrapePerformerUrlEnvelope
    const data: ScrapePerformerUrlData | null | undefined = env.data
    if (data === undefined || data === null) {
      return null
    }
    const one: ScrapedPerformerDto | undefined = data.scrapePerformerURL
    if (one === undefined || one === null) {
      return null
    }
    return one
  }

  /** 响应里若有 GraphQL errors，抛 ApiException（服务端原因原样透出，只有固定文案走 L10n） */
  private throwIfErrors(text: string): void {
    const r: GraphQlErrorInspect = GraphQlErrors.inspect(text)
    if (r.parseError) {
      throw new ApiException(L10n.translate(L10N_KEY_GRAPHQL_PARSE_ERROR))
    }
    if (r.hasError) {
      // 服务端 message 原样抛出：它若恰好等于某个中文 key，翻译会把它误译成别的意思
      throw new ApiException(StashApi.fixedText(
        r.message.length > 0 ? r.message : L10N_KEY_GRAPHQL_ERROR_FALLBACK))
    }
  }

  /** 批量更新短片（评分 / 已整理）；rating<0 表示不改，organized 传 null 表示不改 */
  async bulkUpdateScenes(ids: string[], organized: boolean | null, rating100: number): Promise<boolean> {
    if (ids.length === 0) {
      return false
    }
    let idArr: string = '['
    for (let i = 0; i < ids.length; i++) {
      if (i > 0) {
        idArr = idArr + ','
      }
      idArr = idArr + JSON.stringify(ids[i])
    }
    idArr = idArr + ']'
    let input: string = '{"ids":' + idArr
    if (organized !== null) {
      input = input + ',"organized":' + (organized ? 'true' : 'false')
    }
    if (rating100 >= 0) {
      input = input + ',"rating100":' + rating100.toString()
    }
    input = input + '}'
    const m: string =
      'mutation BulkSceneUpdate($input: BulkSceneUpdateInput!) { bulkSceneUpdate(input: $input) { id } }'
    const text: string = await this.query(m, '{"input":' + input + '}', 60000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'bulkSceneUpdate')
  }

  /** 批量改标签（mode: ADD / REMOVE / SET） */
  async bulkUpdateSceneTags(ids: string[], tagIds: string[], mode: string): Promise<boolean> {
    if (ids.length === 0 || tagIds.length === 0) {
      return false
    }
    let idArr: string = '['
    for (let i = 0; i < ids.length; i++) {
      if (i > 0) {
        idArr = idArr + ','
      }
      idArr = idArr + JSON.stringify(ids[i])
    }
    idArr = idArr + ']'
    let tagArr: string = '['
    for (let i = 0; i < tagIds.length; i++) {
      if (i > 0) {
        tagArr = tagArr + ','
      }
      tagArr = tagArr + JSON.stringify(tagIds[i])
    }
    tagArr = tagArr + ']'
    const input: string = '{"ids":' + idArr + ',"tag_ids":{"ids":' + tagArr + ',"mode":"' + mode + '"}}'
    const m: string =
      'mutation BulkSceneUpdate($input: BulkSceneUpdateInput!) { bulkSceneUpdate(input: $input) { id } }'
    const text: string = await this.query(m, '{"input":' + input + '}', 60000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'bulkSceneUpdate')
  }

  /** 触发扫描；paths 非空时只扫指定目录，rescan=true 强制重扫 */
  async metadataScan(paths: string[], rescan: boolean): Promise<boolean> {
    let input: string = '{'
    const fields: string[] = []
    if (paths.length > 0) {
      fields.push('"paths":' + JSON.stringify(paths))
    }
    if (rescan) {
      fields.push('"rescan":true')
    }
    input = input + fields.join(',') + '}'
    const gq: string = 'mutation { metadataScan(input: ' + input + ') }'
    const text: string = await this.query(gq, '{}', 20000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'metadataScan')
  }

  /** 生成封面（按短片 ID） */
  async generateCovers(sceneIDs: string[]): Promise<boolean> {
    let ids: string = '['
    for (let i = 0; i < sceneIDs.length; i++) {
      if (i > 0) {
        ids = ids + ','
      }
      ids = ids + JSON.stringify(sceneIDs[i])
    }
    ids = ids + ']'
    const gq: string =
      'mutation($sceneIDs: [ID!]!) { metadataGenerate(input: { covers: true, sceneIDs: $sceneIDs }) }'
    const text: string = await this.query(gq, '{"sceneIDs":' + ids + '}', 30000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'metadataGenerate')
  }

  /* ============ 去重 / 合并 / 识别 / 插件 / 标签集合详情 ============ */

  /**
   * 重复短片分组（distance 越小越严格，0 表示完全相同的指纹）
   *
   * 不带 duration_diff：去重页用 files 里的时长在本地过滤，
   * 这样拖动阈值即时生效、放宽阈值也不用重新扫描。
   */
  async findDuplicateScenes(distance: number): Promise<SceneDto[][]> {
    let gq: string = 'query Dup($d: Int) { findDuplicateScenes(distance: $d) {'
    gq = gq + ' id title date rating100 play_count o_counter organized paths { screenshot webp }'
    gq = gq + ' studio { id name } performers { id name } tags { id name }'
    gq = gq + ' files { width height duration size } captions { caption_type } } }'
    const env = JSON.parse(await this.query(gq, '{"d":' + distance.toString() + '}', 60000)) as DupEnvelope
    const data: DupData | undefined | null = env.data
    if (data === undefined || data === null || data.findDuplicateScenes === undefined || data.findDuplicateScenes === null) {
      return []
    }
    return data.findDuplicateScenes
  }

  /** 删除单个短片 */
  async destroyScene(id: string, deleteFile: boolean): Promise<boolean> {
    const gq: string = 'mutation Del($input: SceneDestroyInput!) { sceneDestroy(input: $input) }'
    const vars: string = '{"input":{"id":' + JSON.stringify(id) +
      ',"delete_file":' + (deleteFile ? 'true' : 'false') + ',"delete_generated":false}}'
    const text: string = await this.query(gq, vars, 20000)
    this.throwIfErrors(text)
    return this.mutationOk(text, 'sceneDestroy')
  }

  /** 批量删除短片 */
  async destroyScenes(ids: string[], deleteFile: boolean): Promise<boolean> {
    let arr: string = '['
    for (let i = 0; i < ids.length; i++) {
      if (i > 0) {
        arr = arr + ','
      }
      arr = arr + JSON.stringify(ids[i])
    }
    arr = arr + ']'
    const gq: string = 'mutation Del($input: ScenesDestroyInput!) { scenesDestroy(input: $input) }'
    const vars: string = '{"input":{"ids":' + arr +
      ',"delete_file":' + (deleteFile ? 'true' : 'false') + ',"delete_generated":false}}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    return this.mutationOk(text, 'scenesDestroy')
  }

  /** 合并短片：把 source 并入 destination */
  async mergeScenes(sourceIds: string[], destinationId: string,
    playHistory: boolean, oHistory: boolean, valuesJson: string = ''): Promise<boolean> {
    let arr: string = '['
    for (let i = 0; i < sourceIds.length; i++) {
      if (i > 0) {
        arr = arr + ','
      }
      arr = arr + JSON.stringify(sourceIds[i])
    }
    arr = arr + ']'
    const gq: string =
      'mutation Mg($input: SceneMergeInput!) { sceneMerge(input: $input) { id } }'
    let vars: string = '{"input":{"source":' + arr +
      ',"destination":' + JSON.stringify(destinationId) +
      ',"play_history":' + (playHistory ? 'true' : 'false') +
      ',"o_history":' + (oHistory ? 'true' : 'false')
    if (valuesJson.length > 0) {
      vars = vars + ',"values":' + valuesJson
    }
    vars = vars + '}}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    return this.mutationOk(text, 'sceneMerge')
  }

  /* ---------- stash-box 识别 ---------- */

  /** 服务端配置的 stash-box 源（StashDB / PMV Stash / ThePornDB…） */
  async stashBoxSources(): Promise<StashBoxSource[]> {
    const out: StashBoxSource[] = []
    const gq: string = 'query { configuration { general { stashBoxes { name endpoint } } } }'
    const text: string = await this.query(gq, '{}', 15000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data'] as Record<string, Object> | undefined
    if (data === undefined || data === null) {
      return out
    }
    const cfg = data['configuration'] as Record<string, Object> | undefined
    if (cfg === undefined || cfg === null) {
      return out
    }
    const general = cfg['general'] as Record<string, Object> | undefined
    if (general === undefined || general === null) {
      return out
    }
    const boxes = general['stashBoxes'] as Object[] | undefined
    if (boxes === undefined || boxes === null) {
      return out
    }
    for (let i = 0; i < boxes.length; i++) {
      const b = boxes[i] as Record<string, Object>
      const nm = b['name']
      const ep = b['endpoint']
      if (ep === undefined || ep === null) {
        continue
      }
      out.push(new StashBoxSource(
        nm === undefined || nm === null ? (ep as string) : nm as string, ep as string))
    }
    return out
  }

  /** 工作室层级树：一次取回全量工作室及其父工作室，供列表页构建树视图 */
  async findStudiosTree(): Promise<StudioDto[]> {
    const gq: string =
      'query FindStudiosTree($filter: FindFilterType!) { findStudios(filter: $filter) { studios {' +
      ' id name image_path scene_count rating100 favorite details parent_studio { id name } } } }'
    const vars: string = '{"filter":{"page":1,"per_page":1000,"sort":"name","direction":"ASC"}}'
    const text: string = await this.query(gq, vars, 20000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data'] as Record<string, Object> | undefined
    if (data === undefined || data === null) {
      return []
    }
    const payload = data['findStudios'] as Record<string, Object> | undefined
    if (payload === undefined || payload === null) {
      return []
    }
    const list = payload['studios'] as Object[] | undefined
    return list === undefined || list === null ? [] : list as StudioDto[]
  }

  /** 把短片作为草稿提交到指定 stash-box；返回草稿链接。
   * 上游该 mutation 返回 String 标量（草稿 URL），不是带 id 的对象，
   * 不能走 mutationId（对字符串取 ['id'] 恒为 undefined，链接永远拿不到）。 */
  async submitStashBoxSceneDraft(id: string, stashBoxEndpoint: string): Promise<string> {
    const gq: string =
      'mutation SubmitStashBoxSceneDraft($input: StashBoxDraftSubmissionInput!) {' +
      ' submitStashBoxSceneDraft(input: $input) }'
    const vars: string = '{"input":{"id":' + JSON.stringify(id) +
      ',"stash_box_endpoint":' + JSON.stringify(stashBoxEndpoint) + '}}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const url: Object | undefined = (data as Record<string, Object>)['submitStashBoxSceneDraft']
    return url === undefined || url === null ? '' : url as string
  }

  /** 把短片指纹提交到指定 stash-box，用于关联该站已有条目 */
  async submitStashBoxFingerprints(sceneIds: string[], stashBoxEndpoint: string): Promise<boolean> {
    if (sceneIds.length === 0) {
      return false
    }
    let arr: string = '['
    for (let i = 0; i < sceneIds.length; i++) {
      if (i > 0) {
        arr = arr + ','
      }
      arr = arr + JSON.stringify(sceneIds[i])
    }
    arr = arr + ']'
    const gq: string =
      'mutation SubmitStashBoxFingerprints($input: StashBoxFingerprintSubmissionInput!) {' +
      ' submitStashBoxFingerprints(input: $input) }'
    const vars: string = '{"input":{"scene_ids":' + arr +
      ',"stash_box_endpoint":' + JSON.stringify(stashBoxEndpoint) + '}}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data'] as Record<string, Object> | undefined
    if (data === undefined || data === null) {
      return false
    }
    return data['submitStashBoxFingerprints'] === true
  }

  /**
   * 批量识别（Identify）：按 sources 顺序自动匹配短片元数据（服务端后台任务）。
   * sources 顺序即优先级，第一个命中即采用；只把开启的选项写进 input，
   * 兼容不认新字段的旧服务端。返回服务端任务 id（没有则空串）。
   */
  async identifyScenes(sources: IdentifySource[], setCoverImage: boolean = true,
    setOrganized: boolean = true, skipMultipleMatches: boolean = true,
    skipSingleNamePerformers: boolean = true, paths: string[] = []): Promise<string> {
    if (sources.length === 0) {
      throw new ApiException('请至少选择一个识别来源')
    }
    const mutation: string = await this.identifyMutationName()
    const varDecls: string[] = []
    const inputFields: string[] = []
    const varPairs: string[] = []
    if (setCoverImage) {
      varDecls.push('$setCoverImage: Boolean')
      inputFields.push('setCoverImage: $setCoverImage')
      varPairs.push('"setCoverImage":true')
    }
    if (setOrganized) {
      varDecls.push('$setOrganized: Boolean')
      inputFields.push('setOrganized: $setOrganized')
      varPairs.push('"setOrganized":true')
    }
    if (skipMultipleMatches) {
      varDecls.push('$skipMultipleMatches: Boolean')
      inputFields.push('skipMultipleMatches: $skipMultipleMatches')
      varPairs.push('"skipMultipleMatches":true')
    }
    if (skipSingleNamePerformers) {
      varDecls.push('$skipSingleNamePerformers: Boolean')
      inputFields.push('skipSingleNamePerformers: $skipSingleNamePerformers')
      varPairs.push('"skipSingleNamePerformers":true')
    }
    let srcJson: string = '['
    for (let i = 0; i < sources.length; i++) {
      const s: IdentifySource = sources[i]
      if (i > 0) {
        srcJson = srcJson + ','
      }
      if (s.scraperId.length > 0) {
        srcJson = srcJson + '{"scraper_id":' + JSON.stringify(s.scraperId) + '}'
      } else {
        srcJson = srcJson + '{"stash_box_endpoint":' + JSON.stringify(s.stashBoxEndpoint) + '}'
      }
    }
    srcJson = srcJson + ']'
    varDecls.push('$sources: [IdentifySourceInput!]!')
    inputFields.push('sources: $sources')
    varPairs.push('"sources":' + srcJson)
    if (paths.length > 0) {
      let pathJson: string = '['
      for (let i = 0; i < paths.length; i++) {
        if (i > 0) {
          pathJson = pathJson + ','
        }
        pathJson = pathJson + JSON.stringify(paths[i])
      }
      pathJson = pathJson + ']'
      varDecls.push('$paths: [String!]')
      inputFields.push('paths: $paths')
      varPairs.push('"paths":' + pathJson)
    }
    const gq: string = 'mutation(' + varDecls.join(', ') + ') { ' + mutation +
      '(input: { ' + inputFields.join(', ') + ' }) }'
    const vars: string = '{' + varPairs.join(',') + '}'
    const text: string = await this.query(gq, vars, 60000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data'] as Record<string, Object> | undefined
    if (data === undefined || data === null) {
      return ''
    }
    const raw = data[mutation]
    if (raw === undefined || raw === null) {
      return ''
    }
    if (typeof raw === 'string') {
      return raw
    }
    return ''
  }

  /** 当前服务端可用的识别 mutation 名（0.31+ 为 metadataIdentify，旧版为 identify） */
  private async identifyMutationName(): Promise<string> {
    const fields: string[] = await this.mutationFields()
    if (fields.length === 0) {
      return 'metadataIdentify'
    }
    let hasOld: boolean = false
    for (let i = 0; i < fields.length; i++) {
      if (fields[i] === 'metadataIdentify') {
        return 'metadataIdentify'
      }
      if (fields[i] === 'identify') {
        hasOld = true
      }
    }
    return hasOld ? 'identify' : 'metadataIdentify'
  }

  /** 读取 Mutation 类型支持哪些字段（introspection 被禁用或请求失败时返回空数组） */
  private async mutationFields(): Promise<string[]> {
    const out: string[] = []
    try {
      const gq: string = 'query { __type(name: "Mutation") { fields { name } } }'
      const text: string = await this.query(gq, '{}', 15000)
      const env = JSON.parse(text) as Record<string, Object>
      const errs = env['errors']
      if (errs !== undefined && errs !== null) {
        return out
      }
      const data = env['data'] as Record<string, Object> | undefined
      if (data === undefined || data === null) {
        return out
      }
      const t = data['__type'] as Record<string, Object> | undefined
      if (t === undefined || t === null) {
        return out
      }
      const fields = t['fields'] as Object[] | undefined
      if (fields === undefined || fields === null) {
        return out
      }
      for (let i = 0; i < fields.length; i++) {
        const f = fields[i] as Record<string, Object>
        const nm = f['name']
        if (nm !== undefined && nm !== null) {
          out.push(nm as string)
        }
      }
    } catch (e) {
      return out
    }
    return out
  }

  /** 任务状态：READY / RUNNING / FINISHED / CANCELLED / FAILED；errors 透出，别吞成空串 */
  async jobStatus(jobId: string): Promise<string> {
    const gq: string = 'query($id: ID!) { findJob(input: {id: $id}) { id status error } }'
    const vars: string = '{"id":' + JSON.stringify(jobId) + '}'
    const text: string = await this.query(gq, vars, 15000)
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data'] as Record<string, Object> | undefined
    if (data === undefined || data === null) {
      return ''
    }
    const job = data['findJob'] as Record<string, Object> | undefined
    if (job === undefined || job === null) {
      return ''
    }
    const st = job['status']
    return st === undefined || st === null ? '' : st as string
  }

  /** 单个标签 */
  async findTag(id: string): Promise<TagDto | null> {
    const gq: string =
      'query FindTag($id: ID!) { findTag(id: $id) {' +
      ' id name sort_name description scene_count image_count performer_count studio_count group_count' +
      ' favorite aliases parents { id name } children { id name } } }'
    const env = JSON.parse(await this.query(gq, '{"id":' + JSON.stringify(id) + '}', 15000)) as TagEnvelope
    const data: FindTagData | undefined = env.data
    if (data === undefined || data.findTag === undefined) {
      return null
    }
    return data.findTag
  }

  /** 单个集合 */
  async findGroup(id: string): Promise<GroupDto | null> {
    const gq: string =
      'query FindGroup($id: ID!) { findGroup(id: $id) {' +
      ' id name aliases duration date rating100 director synopsis scene_count urls' +
      ' front_image_path back_image_path studio { id name } tags { id name } } }'
    const env = JSON.parse(await this.query(gq, '{"id":' + JSON.stringify(id) + '}', 15000)) as GroupEnvelope
    const data: FindGroupData | undefined = env.data
    if (data === undefined || data.findGroup === undefined) {
      return null
    }
    return data.findGroup
  }

  /** 单个工作室 */
  async findStudio(id: string): Promise<StudioDto | null> {
    const gq: string =
      'query FindStudio($id: ID!) { findStudio(id: $id) {' +
      ' id name image_path rating100 scene_count details favorite aliases urls organized' +
      ' image_count gallery_count performer_count group_count o_counter tags { id name }' +
      ' parent_studio { id name } child_studios { id name } } }'
    const env = JSON.parse(await this.query(gq, '{"id":' + JSON.stringify(id) + '}', 15000)) as StudioEnvelope
    const data: FindStudioData | undefined = env.data
    if (data === undefined || data.findStudio === undefined) {
      return null
    }
    return data.findStudio
  }
  /** 插件列表 */
  async listPlugins(): Promise<PluginDto[]> {
    const env = JSON.parse(await this.query(
      'query { plugins { id name description version enabled url } }', '{}', 15000)) as PluginsEnvelope
    const data: PluginsData | undefined | null = env.data
    if (data === undefined || data === null || data.plugins === undefined || data.plugins === null) {
      return []
    }
    return data.plugins
  }

  /** 插件任务列表 */
  async listPluginTasks(): Promise<PluginTaskDto[]> {
    const env = JSON.parse(await this.query(
      'query { pluginTasks { name description plugin { id name } } }', '{}', 15000)) as PluginTaskEnvelope
    const data: PluginTasksData | undefined | null = env.data
    if (data === undefined || data === null || data.pluginTasks === undefined || data.pluginTasks === null) {
      return []
    }
    return data.pluginTasks
  }

  /** 启用 / 禁用插件 */
  async setPluginEnabled(id: string, enabled: boolean): Promise<boolean> {
    const gq: string = 'mutation En($m: BoolMap!) { setPluginsEnabled(enabledMap: $m) }'
    const vars: string = '{"m":{' + JSON.stringify(id) + ':' + (enabled ? 'true' : 'false') + '}}'
    const text: string = await this.query(gq, vars, 20000)
    // GraphQL errors 必须抛出：HTTP 200 + errors 时不能按成功处理
    return this.mutationOk(text, 'setPluginsEnabled')
  }

  /** 运行插件任务 */
  async runPluginTask(pluginId: string, taskName: string): Promise<string> {
    const gq: string =
      'mutation Run($pid: ID!, $t: String!) { runPluginTask(plugin_id: $pid, task_name: $t) }'
    const vars: string = '{"pid":' + JSON.stringify(pluginId) + ',"t":' + JSON.stringify(taskName) + '}'
    const text: string = await this.query(gq, vars, 300000)
    // GraphQL errors 必须抛出：否则调用方会把失败当「已执行」
    this.throwIfErrors(text)
    const env = JSON.parse(text) as Record<string, Object>
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const job: Object | undefined = (data as Record<string, Object>)['runPluginTask']
    return job === undefined || job === null ? '' : job as string
  }

  /* ---------------- 批量编辑 / 删除 / 导出 ---------------- */

  /** 把 id 数组转成 JSON 字面量 */
  private idsLiteral(ids: string[]): string {
    let arr: string = '['
    for (let i = 0; i < ids.length; i++) {
      if (i > 0) {
        arr = arr + ','
      }
      arr = arr + JSON.stringify(ids[i])
    }
    return arr + ']'
  }

  /** 批量收藏/评分：favorite -1 不改、0 取消、1 收藏；rating100 < 0 不改、0 清除 */
  private async bulkFavoriteRating(gq: string, key: string, ids: string[],
    favorite: number, rating100: number): Promise<boolean> {
    if (ids.length === 0) {
      return false
    }
    let input: string = '{"ids":' + this.idsLiteral(ids)
    if (favorite >= 0) {
      input = input + ',"favorite":' + (favorite > 0 ? 'true' : 'false')
    }
    if (rating100 >= 0) {
      input = input + ',"rating100":' + rating100.toString()
    }
    input = input + '}'
    return this.mutationOk(await this.query(gq, '{"i":' + input + '}', 60000), key)
  }

  /** 批量更新演员 */
  async bulkUpdatePerformers(ids: string[], favorite: number, rating100: number): Promise<boolean> {
    return this.bulkFavoriteRating(
      'mutation B($i: BulkPerformerUpdateInput!) { bulkPerformerUpdate(input: $i) { id } }',
      'bulkPerformerUpdate', ids, favorite, rating100)
  }

  /** 批量更新工作室 */
  async bulkUpdateStudios(ids: string[], favorite: number, rating100: number): Promise<boolean> {
    return this.bulkFavoriteRating(
      'mutation B($i: BulkStudioUpdateInput!) { bulkStudioUpdate(input: $i) { id } }',
      'bulkStudioUpdate', ids, favorite, rating100)
  }

  /** 批量更新标签 */
  async bulkUpdateTags(ids: string[], favorite: number, rating100: number): Promise<boolean> {
    return this.bulkFavoriteRating(
      'mutation B($i: BulkTagUpdateInput!) { bulkTagUpdate(input: $i) { id } }',
      'bulkTagUpdate', ids, favorite, rating100)
  }

  /** 批量更新合集 */
  async bulkUpdateGroups(ids: string[], favorite: number, rating100: number): Promise<boolean> {
    return this.bulkFavoriteRating(
      'mutation B($i: BulkGroupUpdateInput!) { bulkGroupUpdate(input: $i) { id } }',
      'bulkGroupUpdate', ids, favorite, rating100)
  }

  /** 批量删除演员 */
  async destroyPerformers(ids: string[]): Promise<boolean> {
    if (ids.length === 0) {
      return false
    }
    const gq: string = 'mutation D($i: PerformersDestroyInput!) { performersDestroy(input: $i) }'
    return this.mutationOk(await this.query(gq, '{"i":{"ids":' + this.idsLiteral(ids) + '}}', 120000),
      'performersDestroy')
  }

  /** 批量删除工作室 */
  async destroyStudios(ids: string[]): Promise<boolean> {
    if (ids.length === 0) {
      return false
    }
    const gq: string = 'mutation D($i: StudiosDestroyInput!) { studiosDestroy(input: $i) }'
    return this.mutationOk(await this.query(gq, '{"i":{"ids":' + this.idsLiteral(ids) + '}}', 120000),
      'studiosDestroy')
  }

  /** 批量删除标签 */
  async destroyTags(ids: string[]): Promise<boolean> {
    if (ids.length === 0) {
      return false
    }
    const gq: string = 'mutation D($i: TagsDestroyInput!) { tagsDestroy(input: $i) }'
    return this.mutationOk(await this.query(gq, '{"i":{"ids":' + this.idsLiteral(ids) + '}}', 120000),
      'tagsDestroy')
  }

  /** 批量删除合集 */
  async destroyGroups(ids: string[]): Promise<boolean> {
    if (ids.length === 0) {
      return false
    }
    const gq: string = 'mutation D($i: GroupsDestroyInput!) { groupsDestroy(input: $i) }'
    return this.mutationOk(await this.query(gq, '{"i":{"ids":' + this.idsLiteral(ids) + '}}', 120000),
      'groupsDestroy')
  }

  /**
   * 导出对象：types 为 SCENE / PERFORMER / STUDIO / TAG / GROUP / GALLERY / IMAGE；
   * ids 非空时只导出这些 id（作用于第一个类型）。返回服务端给出的文件路径或 URL。
   */
  async exportObjects(types: string[], ids: string[], includeDependencies: boolean): Promise<string> {
    if (types.length === 0) {
      return ''
    }
    let objs: string = '['
    for (let i = 0; i < types.length; i++) {
      if (i > 0) {
        objs = objs + ','
      }
      let obj: string = '{"type":' + JSON.stringify(types[i])
      if (i === 0 && ids.length > 0) {
        obj = obj + ',"ids":' + this.idsLiteral(ids)
      }
      obj = obj + '}'
      objs = objs + obj
    }
    objs = objs + ']'
    const input: string = '{"objects":' + objs +
      ',"includeDependencies":' + (includeDependencies ? 'true' : 'false') + '}'
    const gq: string = 'mutation E($i: ExportObjectsInput!) { exportObjects(input: $i) }'
    let text: string = ''
    try {
      text = await this.query(gq, '{"i":' + input + '}', 600000)
    } catch (e) {
      // 字段名兼容：部分版本 schema 用 snake_case
      const input2: string = '{"objects":' + objs +
        ',"include_dependencies":' + (includeDependencies ? 'true' : 'false') + '}'
      text = await this.query(gq, '{"i":' + input2 + '}', 600000)
    }
    const env = JSON.parse(text) as Record<string, Object>
    const errs = env['errors']
    if (errs !== undefined && errs !== null) {
      const arr = errs as Record<string, Object>[]
      if (arr.length > 0) {
        const mv = arr[0]['message']
        throw new ApiException(mv === undefined || mv === null ? L10n.translate('导出失败') : mv as string)
      }
    }
    const data = env['data']
    if (data === undefined || data === null) {
      return ''
    }
    const v = (data as Record<string, Object>)['exportObjects']
    return v === undefined || v === null ? '' : v as string
  }
}

/* ==================== 去重 / 合并 / 详情 / 插件 的响应外壳 ==================== */

interface DupData {
  findDuplicateScenes?: SceneDto[][] | null
}

interface DupEnvelope {
  data?: DupData
}

interface TagEnvelope {
  data?: FindTagData
}

interface FindTagData {
  findTag?: TagDto | null
}

interface GroupEnvelope {
  data?: FindGroupData
}

interface FindGroupData {
  findGroup?: GroupDto | null
}

interface PluginEnvelope {
  data?: PluginsData
}

interface PluginsWrapData {
  plugins?: PluginDto[]
}

interface PluginTaskEnvelope {
  data?: PluginTasksData
}

interface PluginTasksData {
  pluginTasks?: PluginTaskDto[] | null
}
interface StudioEnvelope {
  data?: FindStudioData
}

interface FindStudioData {
  findStudio?: StudioDto | null
}

// 档案切换时 AppSettings 通过 CacheRegistry 统一清理，避免 AppSettings 反向 import 本文件
CacheRegistry.register((): void => {
  StashApi.clearServerCaches()
})
