/**
 * StashSift — L10n（ArkTS 原生）
 *
 * 字典 key 直接使用中文源文案，未翻译的条目回退中文。
 * 切换语言时通过 AppStorage('langVersion') 通知页面重建。
 */
import { i18n } from '@kit.LocalizationKit'

export enum AppLanguage {
  SYSTEM = 'system',
  ZH = 'zh',
  EN = 'en',
  JA = 'ja'
}

const EN: Record<string, string> = {
  '连接到 Stash 服务器': 'Connect to Stash Server',
  '档案名称': 'Profile Name',
  '内网地址': 'LAN Address',
  '外网地址': 'WAN Address',
  '请至少填写一个地址': 'Please fill in at least one address',
  '测试连接': 'Test Connection',
  '测试中…': 'Testing…',
  '保存并进入': 'Save and Enter',
  '保存档案': 'Save Profile',
  '主页': 'Home',
  '短片': 'Scenes',
  '收藏': 'Favorites',
  '资料库': 'Library',
  '设置': 'Settings',
  '演员': 'Performers',
  '工作室': 'Studios',
  '标签': 'Tags',
  '集合': 'Groups',
  '外观': 'Appearance',
  '浅色': 'Light',
  '深色': 'Dark',
  '跟随系统': 'System',
  '安全模式': 'Safe Mode',
  '生物识别锁': 'Biometric Lock',
  '已有档案': 'Profiles',
  '加载中…': 'Loading…',
  '文件': 'Files',
  '时长': 'Duration',
  '评分': 'Rating',
  '语言': 'Language',
  '中文': 'Chinese',
  '日本語': 'Japanese',
  '服务器设置': 'Server Settings',
  '全局搜索': 'Global Search',
  '数据导出': 'Data Export',
  '版本发布': 'Releases',
  '导出内容': 'What to export',
  '包含关联对象': 'Include related objects',
  '开始导出': 'Start export',
  '导出中…': 'Exporting…',
  '导出失败': 'Export failed',
  '保存失败': 'Save failed',
  '搜索全部': 'Search everything',
  '搜索历史': 'Search history',
  '查看全部 ›': 'View all ›',
  '没有找到相关内容': 'No results',
  '批量编辑': 'Batch edit',
  '设为收藏': 'Favorite',
  '取消收藏': 'Unfavorite',
  '不改动': 'No change',
  '清除评分': 'Clear rating',
  '处理中…': 'Working…',
  '请选择目标': 'Pick a target',
  '合并到': 'Merge into',
  '导出所选': 'Export selected',
  '全选': 'Select all',
  '取消选择': 'Cancel selection',
  '搜索失败': 'Search failed',
  '切换服务器档案': 'Switch Profile',
  '功能': 'Features',
  '任务队列': 'Task Queue',
  '扫描': 'Scan',
  '媒体库统计': 'Library Stats',
  '刮削': 'Scrape',
  '批量识别': 'Identify',
  '刮削器安装': 'Scraper Packages',
  '刮削演员': 'Scrape Performers',
  '插件': 'Plugins',
  '网络日志': 'Network Log',
  '网络诊断': 'Network Diagnostics',
  '诊断': 'Diagnostics',
  '关于': 'About',
  '查看项目与下载更新': 'View project and downloads',
  '扫描 / 生成 / 清理任务进度': 'Scan / generate / cleanup task progress',
  '增量 / 全量 / 指定文件夹扫描': 'Incremental / full / folder scan',
  '查看数量 / 大小 / 时长汇总': 'Count / size / duration summary',
  '刮削 / Fantia 刮削': 'Scrape / Fantia scrape',
  '按来源顺序自动匹配短片元数据': 'Auto-match scene metadata by source order',
  '从索引源安装 / 卸载刮削器包': 'Install / uninstall scraper packages',
  '管理 Stash 插件与插件任务': 'Manage Stash plugins and tasks',
  '查看 GraphQL 请求记录': 'View GraphQL request log',
  '连接 / 延迟 / 请求统计': 'Connection / latency / request stats',
  '自动切换内外网': 'Auto Switch LAN/WAN',
  '已关闭自动切换，使用上次选择的地址': 'Auto switch off; using last selected address',
  '当前档案': 'Current Profile',
  '档案名': 'Profile',
  '内网': 'LAN',
  '外网': 'WAN',
  '当前生效地址': 'Active Address',
  '生效地址': 'Active Address',
  '地址探测': 'Address Probe',
  '服务端': 'Server',
  '请求统计': 'Request Stats',
  '一键复测': 'Run Probe',
  '重新测速并选路': 'Re-test & Select',
  '探测中…': 'Probing…',
  '最小': 'Min',
  '平均': 'Avg',
  '最大': 'Max',
  '成功': 'OK',
  '失败': 'Failed',
  '暂无数据': 'No data',
  '暂无请求记录': 'No requests recorded',
  '清除': 'Clear',
  '已清除': 'Cleared',
  '次': 'times',
  '成功率': 'Success rate',
  '最近失败': 'Last failure',
  '操作': 'Operation',
  '次数': 'Count',
  '平均/最大': 'Avg / Max',
  '未配置': 'Not configured',
  '未检测': 'Not checked',
  '保存的筛选': 'Saved Filters',
  '保存当前筛选': 'Save Current',
  '筛选名称': 'Filter name',
  '请输入筛选名称': 'Please enter a filter name',
  '已保存': 'Saved',
  '保存': 'Save',
  '取消': 'Cancel',
  '删除': 'Delete',
  '覆盖': 'Overwrite',
  '没有保存的筛选': 'No saved filters',
  '应用': 'Apply',
  '整理状态': 'Organized',
  '不限': 'Any',
  '已整理': 'Organized',
  '未整理': 'Unorganized',
  '分辨率': 'Resolution',
  '加入日期': 'Date Added',
  '按名称查找': 'Search by Name',
  '收起': 'Collapse',
  '展开': 'Expand',
  '重置': 'Reset',
  '应用筛选': 'Apply Filters',
  '清空': 'Clear',
  '搜索': 'Search',
  '搜索中…': 'Searching…',
  '没有短片': 'No scenes',
  '没有演员': 'No performers',
  '没有工作室': 'No studios',
  '没有标签': 'No tags',
  '没有集合': 'No groups',
  '没有收藏': 'No favorites',
  '重试': 'Retry',
  '刷新': 'Refresh',
  '返回': 'Back',
  '更新': 'Update',
  '更新到': 'Update to',
  '卸载': 'Uninstall',
  '已安装': 'Installed',
  '可安装': 'Available',
  '安装': 'Install',
  '刷新列表': 'Refresh List',
  '索引源': 'Index Source',
  '来源': 'Source',
  '版本': 'Version',
  '已提交': 'Submitted',
  '等待完成…': 'Waiting…',
  '操作完成': 'Done',
  '操作失败': 'Failed',
  '已取消': 'Cancelled',
  '（任务 #': ' (job #',
  '操作已完成，但列表刷新失败': 'Done, but refreshing the list failed',
  '操作已提交，状态未确认（任务 #': 'Submitted, status unconfirmed (job #',
  '已安装（其它来源）': 'Installed (other source)',
  '部分已安装刮削器的来源未知，无法判断更新': 'Some installed scrapers have an unknown source, so updates cannot be checked',
  '来源未知，无法判断更新': 'Source unknown; cannot check for updates',
  '正在重试…': 'Retrying…',
  '加载失败': 'Load failed',
  '空闲': 'Idle',
  '共 ': 'Total ',
  ' 个任务': ' tasks',
  '还没有成功加载任务队列，网络恢复后会自动刷新': 'The task queue has not loaded yet; it will refresh automatically when the network recovers',
  '服务端返回错误': 'Server returned an error',
  '服务端响应无法解析': 'Unable to parse the server response',
  '短片详情': 'Scene Details',
  '去重': 'Dedupe',
  '统计': 'Stats',
  'Fantia 刮削': 'Fantia Scrape'
}

const JA: Record<string, string> = {
  '连接到 Stash 服务器': 'Stash サーバーに接続',
  '档案名称': 'プロファイル名',
  '内网地址': 'LAN アドレス',
  '外网地址': 'WAN アドレス',
  '请至少填写一个地址': '少なくとも1つのアドレスを入力してください',
  '测试连接': '接続テスト',
  '测试中…': 'テスト中…',
  '保存并进入': '保存して開始',
  '保存档案': 'プロファイルを保存',
  '主页': 'ホーム',
  '短片': 'シーン',
  '收藏': 'お気に入り',
  '资料库': 'ライブラリ',
  '设置': '設定',
  '演员': '出演者',
  '工作室': 'スタジオ',
  '标签': 'タグ',
  '集合': 'コレクション',
  '外观': '外観',
  '浅色': 'ライト',
  '深色': 'ダーク',
  '跟随系统': 'システム',
  '安全模式': 'セーフモード',
  '生物识别锁': '生体認証ロック',
  '已有档案': 'プロファイル',
  '加载中…': '読み込み中…',
  '文件': 'ファイル',
  '时长': '再生時間',
  '评分': '評価',
  '语言': '言語',
  '中文': '中国語',
  '日本語': '日本語',
  '服务器设置': 'サーバー設定',
  '切换服务器档案': 'プロファイル切替',
  '功能': '機能',
  '任务队列': 'タスクキュー',
  '扫描': 'スキャン',
  '媒体库统计': 'ライブラリ統計',
  '刮削': 'スクレイプ',
  '批量识别': '一括識別',
  '刮削器安装': 'スクレイパーパッケージ',
  '刮削演员': '出演者をスクレイプ',
  '插件': 'プラグイン',
  '网络日志': 'ネットワークログ',
  '网络诊断': 'ネットワーク診断',
  '诊断': '診断',
  '关于': 'このアプリについて',
  '查看项目与下载更新': 'プロジェクトと更新を表示',
  '扫描 / 生成 / 清理任务进度': 'スキャン / 生成 / 整理タスクの進捗',
  '增量 / 全量 / 指定文件夹扫描': '増分 / 全体 / フォルダ指定スキャン',
  '查看数量 / 大小 / 时长汇总': '件数 / サイズ / 再生時間の集計',
  '刮削 / Fantia 刮削': 'スクレイプ / Fantia スクレイプ',
  '按来源顺序自动匹配短片元数据': 'ソース順にシーンのメタデータを自動照合',
  '从索引源安装 / 卸载刮削器包': 'インデックスからパッケージを導入 / 削除',
  '管理 Stash 插件与插件任务': 'Stash プラグインとタスクを管理',
  '查看 GraphQL 请求记录': 'GraphQL リクエストログを表示',
  '连接 / 延迟 / 请求统计': '接続 / 遅延 / リクエスト統計',
  '自动切换内外网': 'LAN/WAN 自動切替',
  '已关闭自动切换，使用上次选择的地址': '自動切替はオフ。前回のアドレスを使用',
  '当前档案': '現在のプロファイル',
  '档案名': 'プロファイル',
  '内网': 'LAN',
  '外网': 'WAN',
  '当前生效地址': '有効なアドレス',
  '生效地址': '有効なアドレス',
  '地址探测': 'アドレス計測',
  '服务端': 'サーバー',
  '请求统计': 'リクエスト統計',
  '一键复测': '再計測',
  '重新测速并选路': '再計測して選択',
  '探测中…': '計測中…',
  '最小': '最小',
  '平均': '平均',
  '最大': '最大',
  '成功': '成功',
  '失败': '失敗',
  '暂无数据': 'データなし',
  '暂无请求记录': 'リクエスト記録なし',
  '清除': 'クリア',
  '已清除': 'クリアしました',
  '次': '回',
  '成功率': '成功率',
  '最近失败': '直近の失敗',
  '操作': '操作',
  '次数': '回数',
  '平均/最大': '平均 / 最大',
  '未配置': '未設定',
  '未检测': '未確認',
  '保存的筛选': '保存したフィルター',
  '保存当前筛选': '現在のフィルターを保存',
  '筛选名称': 'フィルター名',
  '请输入筛选名称': 'フィルター名を入力してください',
  '已保存': '保存しました',
  '保存': '保存',
  '取消': 'キャンセル',
  '删除': '削除',
  '覆盖': '上書き',
  '没有保存的筛选': '保存したフィルターはありません',
  '应用': '適用',
  '整理状态': '整理状態',
  '不限': '指定なし',
  '已整理': '整理済み',
  '未整理': '未整理',
  '分辨率': '解像度',
  '加入日期': '追加日',
  '按名称查找': '名前で検索',
  '收起': '閉じる',
  '展开': '開く',
  '重置': 'リセット',
  '应用筛选': 'フィルターを適用',
  '清空': 'クリア',
  '搜索': '検索',
  '搜索中…': '検索中…',
  '没有短片': 'シーンがありません',
  '没有演员': '出演者がいません',
  '没有工作室': 'スタジオがありません',
  '没有标签': 'タグがありません',
  '没有集合': 'コレクションがありません',
  '没有收藏': 'お気に入りがありません',
  '重试': '再試行',
  '刷新': '更新',
  '返回': '戻る',
  '更新': '更新',
  '更新到': '更新する',
  '卸载': 'アンインストール',
  '已安装': 'インストール済み',
  '可安装': 'インストール可能',
  '安装': 'インストール',
  '刷新列表': 'リストを更新',
  '索引源': 'インデックスソース',
  '来源': 'ソース',
  '版本': 'バージョン',
  '已提交': '送信済み',
  '等待完成…': '完了待ち…',
  '操作完成': '完了',
  '操作失败': '失敗',
  '已取消': 'キャンセル済み',
  '（任务 #': '（タスク #',
  '操作已完成，但列表刷新失败': '完了しましたが、リストの更新に失敗しました',
  '操作已提交，状态未确认（任务 #': '送信済み、状態未確認（タスク #',
  '已安装（其它来源）': 'インストール済み（別のソース）',
  '部分已安装刮削器的来源未知，无法判断更新': '一部のインストール済みスクレイパーは取得元が不明なため、更新を確認できません',
  '来源未知，无法判断更新': '取得元が不明なため更新を確認できません',
  '正在重试…': '再試行中…',
  '加载失败': '読み込み失敗',
  '空闲': 'アイドル',
  '共 ': '合計 ',
  ' 个任务': ' 件のタスク',
  '还没有成功加载任务队列，网络恢复后会自动刷新': 'タスクキューをまだ読み込めていません。ネットワークが回復すると自動的に更新されます',
  '服务端返回错误': 'サーバーがエラーを返しました',
  '服务端响应无法解析': 'サーバーの応答を解析できません',
  '短片详情': 'シーン詳細',
  '去重': '重複整理',
  '统计': '統計',
  'Fantia 刮削': 'Fantia スクレイプ'
}

export class L10n {
  static preference: AppLanguage = AppLanguage.SYSTEM

  /** 跟随系统时解析出实际语言代码 */
  private static systemCode(): string {
    try {
      const lang: string = i18n.System.getSystemLanguage()
      const low: string = lang.toLowerCase()
      if (low.indexOf('ja') === 0) {
        return 'ja'
      }
      if (low.indexOf('en') === 0) {
        return 'en'
      }
      return 'zh'
    } catch (e) {
      return 'zh'
    }
  }

  static translate(source: string): string {
    let code: string = 'zh'
    if (L10n.preference === AppLanguage.SYSTEM) {
      code = L10n.systemCode()
    } else if (L10n.preference === AppLanguage.EN) {
      code = 'en'
    } else if (L10n.preference === AppLanguage.JA) {
      code = 'ja'
    }
    if (code === 'en') {
      const v: string | undefined = EN[source]
      return v === undefined ? source : v
    }
    if (code === 'ja') {
      const v: string | undefined = JA[source]
      return v === undefined ? source : v
    }
    return source
  }

  /** 应用语言并通知界面重建 */
  static apply(pref: AppLanguage): void {
    L10n.preference = pref
    try {
      AppStorage.setOrCreate('langVersion', Date.now())
    } catch (e) {
      console.error('[L10n] publish langVersion failed')
    }
  }

  static fromCode(code: string): AppLanguage {
    if (code === 'zh') {
      return AppLanguage.ZH
    }
    if (code === 'en') {
      return AppLanguage.EN
    }
    if (code === 'ja') {
      return AppLanguage.JA
    }
    return AppLanguage.SYSTEM
  }
}