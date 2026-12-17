/**
 * StashSift — GraphQL 响应解析（纯函数，便于单测）
 *
 * 把 envelope / data / 字段为 null 的兜底从 StashApi 网络层抽出来，
 * 用例可直接断言 jobQueue:null、data:null、缺字段、非法 JSON、errors 等分支。
 */
import { JobDto } from '../models/Models'
import { GraphQlErrors, GraphQlErrorInspect, GRAPHQL_ERROR_FALLBACK, GRAPHQL_PARSE_ERROR } from './GraphQlErrors'

export class JobQueueParseResult {
  /** 非空表示应抛 ApiException 的错误文案 */
  errorText: string = ''
  jobs: JobDto[] = []
}

export class GraphQlParse {
  static jobQueue(text: string): JobQueueParseResult {
    const out: JobQueueParseResult = new JobQueueParseResult()
    const err: GraphQlErrorInspect = GraphQlErrors.inspect(text)
    if (err.parseError) {
      out.errorText = GRAPHQL_PARSE_ERROR
      return out
    }
    if (err.hasError) {
      out.errorText = err.message.length > 0 ? err.message : GRAPHQL_ERROR_FALLBACK
      return out
    }
    let env: Record<string, Object>
    try {
      env = JSON.parse(text) as Record<string, Object>
    } catch (e) {
      out.errorText = GRAPHQL_PARSE_ERROR
      return out
    }
    const data: Object | undefined | null = env['data']
    if (data === undefined || data === null || typeof data !== 'object' || Array.isArray(data)) {
      return out
    }
    const d: Record<string, Object> = data as Record<string, Object>
    const raw: Object | undefined | null = d['jobQueue']
    if (raw === undefined || raw === null) {
      return out
    }
    if (!Array.isArray(raw)) {
      return out
    }
    out.jobs = raw as JobDto[]
    return out
  }
}
