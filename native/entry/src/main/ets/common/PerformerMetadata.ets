/** 演员资料：界面中文选项与服务端原始值之间的映射。 */
export class MetadataOption {
  value: string = ''
  label: string = ''

  constructor(value: string, label: string) {
    this.value = value
    this.label = label
  }
}

export const COUNTRIES: MetadataOption[] = [
  new MetadataOption('JP', '日本'), new MetadataOption('CN', '中国大陆'),
  new MetadataOption('TW', '中国台湾'), new MetadataOption('HK', '中国香港'),
  new MetadataOption('MO', '中国澳门'), new MetadataOption('KR', '韩国'),
  new MetadataOption('KP', '朝鲜'), new MetadataOption('US', '美国'),
  new MetadataOption('CA', '加拿大'), new MetadataOption('MX', '墨西哥'),
  new MetadataOption('BR', '巴西'), new MetadataOption('AR', '阿根廷'),
  new MetadataOption('CL', '智利'), new MetadataOption('CO', '哥伦比亚'),
  new MetadataOption('PE', '秘鲁'), new MetadataOption('VE', '委内瑞拉'),
  new MetadataOption('GB', '英国'), new MetadataOption('IE', '爱尔兰'),
  new MetadataOption('FR', '法国'), new MetadataOption('DE', '德国'),
  new MetadataOption('IT', '意大利'), new MetadataOption('ES', '西班牙'),
  new MetadataOption('PT', '葡萄牙'), new MetadataOption('NL', '荷兰'),
  new MetadataOption('BE', '比利时'), new MetadataOption('LU', '卢森堡'),
  new MetadataOption('CH', '瑞士'), new MetadataOption('AT', '奥地利'),
  new MetadataOption('DK', '丹麦'), new MetadataOption('SE', '瑞典'),
  new MetadataOption('NO', '挪威'), new MetadataOption('FI', '芬兰'),
  new MetadataOption('IS', '冰岛'), new MetadataOption('PL', '波兰'),
  new MetadataOption('CZ', '捷克'), new MetadataOption('SK', '斯洛伐克'),
  new MetadataOption('HU', '匈牙利'), new MetadataOption('RO', '罗马尼亚'),
  new MetadataOption('BG', '保加利亚'), new MetadataOption('GR', '希腊'),
  new MetadataOption('EE', '爱沙尼亚'), new MetadataOption('LV', '拉脱维亚'),
  new MetadataOption('LT', '立陶宛'), new MetadataOption('UA', '乌克兰'),
  new MetadataOption('RU', '俄罗斯'), new MetadataOption('BY', '白俄罗斯'),
  new MetadataOption('RS', '塞尔维亚'), new MetadataOption('HR', '克罗地亚'),
  new MetadataOption('SI', '斯洛文尼亚'), new MetadataOption('TR', '土耳其'),
  new MetadataOption('IL', '以色列'), new MetadataOption('IN', '印度'),
  new MetadataOption('TH', '泰国'), new MetadataOption('VN', '越南'),
  new MetadataOption('PH', '菲律宾'), new MetadataOption('ID', '印度尼西亚'),
  new MetadataOption('MY', '马来西亚'), new MetadataOption('SG', '新加坡'),
  new MetadataOption('AU', '澳大利亚'), new MetadataOption('NZ', '新西兰'),
  new MetadataOption('ZA', '南非'), new MetadataOption('EG', '埃及')
]

export const HAIR_COLORS: MetadataOption[] = [
  new MetadataOption('Black', '黑色'), new MetadataOption('Brunette', '深褐色'),
  new MetadataOption('Brown', '棕色'), new MetadataOption('Dark Brown', '深棕色'),
  new MetadataOption('Light Brown', '浅棕色'), new MetadataOption('Blonde', '金色'),
  new MetadataOption('Auburn', '红棕色'), new MetadataOption('Red', '红色'),
  new MetadataOption('Grey', '灰色'), new MetadataOption('Gray', '灰色'),
  new MetadataOption('White', '白色'), new MetadataOption('Pink', '粉色'),
  new MetadataOption('Blue', '蓝色'), new MetadataOption('Purple', '紫色'),
  new MetadataOption('Green', '绿色'), new MetadataOption('Various', '多种颜色'),
  new MetadataOption('Other', '其他')
]

export const EYE_COLORS: MetadataOption[] = [
  new MetadataOption('Brown', '棕色'), new MetadataOption('Black', '黑色'),
  new MetadataOption('Blue', '蓝色'), new MetadataOption('Green', '绿色'),
  new MetadataOption('Hazel', '淡褐色'), new MetadataOption('Grey', '灰色'),
  new MetadataOption('Gray', '灰色'), new MetadataOption('Amber', '琥珀色'),
  new MetadataOption('Violet', '紫色'), new MetadataOption('Red', '红色'),
  new MetadataOption('Other', '其他')
]

export const BREAST_TYPES: MetadataOption[] = [
  new MetadataOption('Natural', '天然'), new MetadataOption('Fake', '人工'),
  new MetadataOption('Augmented', '人工'), new MetadataOption('Na', '未知'),
  new MetadataOption('Unknown', '未知'), new MetadataOption('Other', '其他')
]

export const ETHNICITIES: MetadataOption[] = [
  new MetadataOption('Asian', '亚洲'), new MetadataOption('Caucasian', '白人'),
  new MetadataOption('Black', '黑人'), new MetadataOption('Latin', '拉丁'),
  new MetadataOption('Latino', '拉丁'), new MetadataOption('Latina', '拉丁'),
  new MetadataOption('Mixed', '混血'), new MetadataOption('Middle Eastern', '中东'),
  new MetadataOption('Indian', '印度'), new MetadataOption('Native American', '原住民'),
  new MetadataOption('Pacific Islander', '太平洋岛民')
]

function metadataText(v: string, options: MetadataOption[]): string {
  const s: string = v.trim()
  for (let i = 0; i < options.length; i++) {
    if (options[i].value.toLowerCase() === s.toLowerCase()) {
      return options[i].label
    }
  }
  return s
}

export function countryText(v: string): string {
  const s: string = v.trim()
  if (s.toLowerCase() === 'japan') {
    return '日本'
  }
  return metadataText(s, COUNTRIES)
}

export function hairColorText(v: string): string {
  return metadataText(v, HAIR_COLORS)
}

export function eyeColorText(v: string): string {
  return metadataText(v, EYE_COLORS)
}

export function breastTypeText(v: string): string {
  return metadataText(v, BREAST_TYPES)
}

export function ethnicityText(v: string): string {
  return metadataText(v, ETHNICITIES)
}

/** 「清空」写回值：服务端收到空串会把该字段置空 */
export const CLEAR_VALUE: string = ''

/**
 * 未收录的历史值也显示在当前选项中，不会被编辑面板静默清掉。
 *
 * 清空入口放在字段旁的按钮上（写回 CLEAR_VALUE），不塞进选项列表：
 * 这样「当前值是表外值」时也不会把清空项挤掉，选项列表本身保持纯只读，
 * 将来要加自定义输入（表外值手填）时不必再改这里的取舍。
 */
export function optionsWithCurrent(options: MetadataOption[], current: string): MetadataOption[] {
  const out: MetadataOption[] = options.slice()
  const s: string = current.trim()
  if (s.length > 0 && metadataText(s, options) === s) {
    out.push(new MetadataOption(s, s))
  }
  return out
}
