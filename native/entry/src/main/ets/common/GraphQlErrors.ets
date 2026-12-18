/**
 * StashSift — GraphQL errors 字段检查（纯函数，便于单测）
 */

import { L10N_KEY_GRAPHQL_ERROR_FALLBACK, L10N_KEY_GRAPHQL_PARSE_ERROR } from './L10nKeys'

/** 固定错误文案的 key 收在 L10nKeys（GraphQlErrors / GraphQlParse / StashApi 共用） */
export const GRAPHQL_ERROR_FALLBACK: string = L10N_KEY_GRAPHQL_ERROR_FALLBACK
export const GRAPHQL_PARSE_ERROR: string = L10N_KEY_GRAPHQL_PARSE_ERROR

export class GraphQlErrorInspect {
  /** 响应为空或不是合法 JSON 对象 */
  parseError: boolean = false
  /** 响应里带非空 errors */
  hasError: boolean = false
  /** 第一条错误信息；取不到时为中性兜底文案 */
  message: string = ''
}

export class GraphQlErrors {
  static inspect(text: string | undefined | null): GraphQlErrorInspect {
    const out: GraphQlErrorInspect = new GraphQlErrorInspect()
    const trimmed: string = text === undefined || text === null ? '' : text.trim()
    if (trimmed.length === 0) {
      out.parseError = true
      return out
    }
    let parsed: Object | null = null
    try {
      parsed = JSON.parse(trimmed) as Object
    } catch (e) {
      out.parseError = true
      return out
    }
    if (parsed === null || parsed === undefined || typeof parsed !== 'object' || Array.isArray(parsed)) {
      out.parseError = true
      return out
    }
    const env: Record<string, Object> = parsed as Record<string, Object>
    const errs: Object | undefined | null = env['errors']
    if (errs === undefined || errs === null) {
      return out
    }
    let msg: string = ''
    if (Array.isArray(errs)) {
      const arr: Object[] = errs as Object[]
      if (arr.length === 0) {
        return out
      }
      out.hasError = true
      msg = GraphQlErrors.firstMessage(arr[0])
    } else {
      // errors 不是数组时也不抛 TypeError：能取到 message / 字符串就用，否则中性兜底
      out.hasError = true
      msg = GraphQlErrors.firstMessage(errs)
    }
    out.message = msg.length > 0 ? msg : GRAPHQL_ERROR_FALLBACK
    return out
  }

  private static firstMessage(v: Object | null | undefined): string {
    if (v === undefined || v === null) {
      return ''
    }
    if (typeof v === 'string') {
      return (v as string).trim()
    }
    if (typeof v === 'object') {
      const rec: Record<string, Object> = v as Record<string, Object>
      const mv: Object | undefined | null = rec['message']
      if (mv !== undefined && mv !== null && typeof mv === 'string') {
        return (mv as string).trim()
      }
    }
    return ''
  }
}
