/**
 * StashSift — 文案占位符填充（纯函数，便于单测）
 *
 * 模板里的 {0} / {1} 按传入值替换。所有括号与冒号都写在模板里，
 * 由 L10n 表按语言给出，调用方不再自己拼半角 / 全角标点。
 */
export class TextTemplate {
  static fill(template: string, values: string[]): string {
    if (template.length === 0 || values.length === 0) {
      return template
    }
    let out: string = template
    for (let i = 0; i < values.length; i++) {
      const token: string = '{' + i.toString() + '}'
      const v: string = values[i] === undefined || values[i] === null ? '' : values[i]
      out = out.split(token).join(v)
    }
    return out
  }
}
