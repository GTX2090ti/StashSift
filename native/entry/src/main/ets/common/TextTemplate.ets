/**
 * StashSift — 文案占位符填充（纯函数，便于单测）
 *
 * 模板里的 {0} / {1} 按传入值替换。所有括号与冒号都写在模板里，
 * 由 L10n 表按语言给出，调用方不再自己拼半角 / 全角标点。
 */
export class TextTemplate {
  /**
   * 单遍扫描模板，同时替换所有 {n}：
   * - 替换值按字面量拼接，不走 String.replace 的 $1 / $& 等替换模式语义；
   * - 替换值里即使含有 {1} 之类的占位符也不会被二次替换；
   * - 越界或非数字占位符原样保留。
   */
  static fill(template: string, values: string[]): string {
    if (template.length === 0 || values.length === 0) {
      return template
    }
    let out: string = ''
    let i: number = 0
    while (i < template.length) {
      const open: number = template.indexOf('{', i)
      if (open < 0) {
        out = out + template.substring(i)
        break
      }
      const close: number = template.indexOf('}', open + 1)
      if (close < 0) {
        out = out + template.substring(i)
        break
      }
      const digits: string = template.substring(open + 1, close)
      if (!TextTemplate.isDigits(digits)) {
        // 不是 {数字}：原样保留到 '{' 为止，从它后面继续找下一个占位符
        out = out + template.substring(i, open + 1)
        i = open + 1
        continue
      }
      out = out + template.substring(i, open)
      const idx: number = parseInt(digits, 10)
      if (idx >= 0 && idx < values.length) {
        const v: string = values[idx]
        out = out + (v === undefined || v === null ? '' : v)
      } else {
        out = out + template.substring(open, close + 1)
      }
      i = close + 1
    }
    return out
  }

  private static isDigits(s: string): boolean {
    if (s.length === 0) {
      return false
    }
    for (let i = 0; i < s.length; i++) {
      const c: string = s.charAt(i)
      if (c < '0' || c > '9') {
        return false
      }
    }
    return true
  }
}
