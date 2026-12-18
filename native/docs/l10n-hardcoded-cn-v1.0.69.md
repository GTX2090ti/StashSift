# StashSift v1.0.69 — 硬编码中文清单（清单 A / 清单 B）

- 基线：`5f131a5`（v1.0.68/868），分支：`GTX2090ti/fix-v1-0-69-review`（目标 v1.0.69/869）。
- 扫描范围：`native/entry/src/main/ets/**/*.ets`（排除 `settings/L10nTables.ets` 与 `common/L10nKeys.ets`，前者是词表、后者是集中常量）。
- 扫描口径：状态机剥离 `//` 与 `/* ... */` 注释后提取所有单引号 / 双引号 / 反引号字符串字面量；取其中包含 CJK 统一表意文字（U+4E00–U+9FFF）的字面量；直接作为 `L10n.translate(...)` 参数的字面量 key 视为「已走 L10n」，不计入硬编码；其余一律计入。
- 结果：基线 51 个文件 / 1800 处；当前 46 个文件 / 1745 处；本轮清掉 55 处，新增硬编码中文 0 处。

## 清单 A：本轮清掉的硬编码中文（55 处，按基线文件:行号）

| 基线 文件:行号 | 原中文串 | 现在走的 L10n key / 常量 |
|---|---|---|
| `common/GraphQlErrors.ets:5` | `服务端返回错误` | L10N_KEY_GRAPHQL_ERROR_FALLBACK（key `服务端返回错误`） |
| `common/GraphQlErrors.ets:6` | `服务端响应无法解析` | L10N_KEY_GRAPHQL_PARSE_ERROR（key `服务端响应无法解析`） |
| `common/ScraperIndex.ets:23` | `来源未知，无法判断更新` | L10N_KEY_UNKNOWN_SOURCE_UPDATE_HINT（key `来源未知，无法判断更新`；ScraperStorePage 动态翻译改为常量引用） |
| `common/TaskStatus.ets:10` | `已完成` | L10N_KEY_TASK_STATUS_FINISHED（key `已完成`） |
| `common/TaskStatus.ets:13` | `进行中` | L10N_KEY_TASK_STATUS_RUNNING（key `进行中`） |
| `common/TaskStatus.ets:16` | `失败` | L10N_KEY_TASK_STATUS_FAILED（key `失败`） |
| `common/TaskStatus.ets:19` | `已取消` | L10N_KEY_TASK_STATUS_CANCELLED（key `已取消`） |
| `common/TaskStatus.ets:22` | `停止中` | L10N_KEY_TASK_STATUS_STOPPING（key `停止中`） |
| `common/TaskStatus.ets:25` | `排队中` | L10N_KEY_TASK_STATUS_READY（key `排队中`） |
| `components/GlassDock.ets:33` | `主页` | L10N_KEY_TAB_HOME（key `主页`） |
| `components/GlassDock.ets:33` | `短片` | L10N_KEY_TAB_SCENES（key `短片`） |
| `components/GlassDock.ets:33` | `收藏` | L10N_KEY_TAB_FAVORITES（key `收藏`） |
| `components/GlassDock.ets:33` | `资料库` | L10N_KEY_TAB_LIBRARY（key `资料库`） |
| `components/GlassDock.ets:33` | `设置` | L10N_KEY_TAB_SETTINGS（key `设置`） |
| `models/SceneHealth.ets:29` | `未整理` | L10N_KEY_HEALTH_UNORGANIZED（label，key `未整理`） |
| `models/SceneHealth.ets:29` | `还没标记为已整理` | L10N_KEY_HEALTH_UNORGANIZED_HINT（hint，key `还没标记为已整理`） |
| `models/SceneHealth.ets:30` | `无演员` | L10N_KEY_HEALTH_NO_PERFORMERS（label，key `无演员`） |
| `models/SceneHealth.ets:30` | `一个演员都没有` | L10N_KEY_HEALTH_NO_PERFORMERS_HINT（hint，key `一个演员都没有`） |
| `models/SceneHealth.ets:31` | `无标签` | L10N_KEY_HEALTH_NO_TAGS（label，key `无标签`） |
| `models/SceneHealth.ets:31` | `一个标签都没有` | L10N_KEY_HEALTH_NO_TAGS_HINT（hint，key `一个标签都没有`） |
| `models/SceneHealth.ets:32` | `0 分` | L10N_KEY_HEALTH_UNRATED（label，key `0 分`） |
| `models/SceneHealth.ets:32` | `没有评分（未评分）` | L10N_KEY_HEALTH_UNRATED_HINT（hint，key `没有评分（未评分）`） |
| `models/SceneHealth.ets:33` | `缺文件` | L10N_KEY_HEALTH_NO_FILES（label，key `缺文件`） |
| `models/SceneHealth.ets:33` | `没有文件记录` | L10N_KEY_HEALTH_NO_FILES_HINT（hint，key `没有文件记录`） |
| `pages/LibraryPage.ets:25` | `演员` | L10N_KEY_LIBRARY_PERFORMERS（key `演员`） |
| `pages/LibraryPage.ets:25` | `工作室` | L10N_KEY_LIBRARY_STUDIOS（key `工作室`） |
| `pages/LibraryPage.ets:25` | `标签` | L10N_KEY_LIBRARY_TAGS（key `标签`） |
| `pages/LibraryPage.ets:25` | `集合` | L10N_KEY_LIBRARY_GROUPS（key `集合`） |
| `pages/LibraryPage.ets:25` | `去重` | L10N_KEY_LIBRARY_DEDUPE（key `去重`） |
| `pages/LibraryPage.ets:169` | `进入` | 整句模板 key `进入 {0}`（TextTemplate.fill + L10n.translate） |
| `pages/ScraperStorePage.ets:207` | `读取已安装…` | key `读取已安装…` |
| `pages/ScraperStorePage.ets:211` | `读取可用列表（索引可能较慢）…` | key `读取可用列表（索引可能较慢）…` |
| `pages/ScraperStorePage.ets:218` | `已安装` | 整句模板 key `已安装 {0} 个，可用 {1} 个` |
| `pages/ScraperStorePage.ets:219` | ` 个，可用` | 整句模板 key `已安装 {0} 个，可用 {1} 个` |
| `pages/ScraperStorePage.ets:219` | ` 个` | 整句模板 key `已安装 {0} 个，可用 {1} 个` |
| `pages/ScraperStorePage.ets:234` | `连不上索引源（网络被墙或超时）：换一个能访问的索引地址再试。` | key `连不上索引源（网络被墙或超时）：换一个能访问的索引地址再试。` |
| `pages/ScraperStorePage.ets:237` | `索引地址 404：确认填的是 index.yml 的完整地址。` | key `索引地址 404：确认填的是 index.yml 的完整地址。` |
| `pages/ScraperStorePage.ets:240` | `索引源返回 403：被反爬拦截，换镜像源再试。` | key `索引源返回 403：被反爬拦截，换镜像源再试。` |
| `pages/ScraperStorePage.ets:242` | `加载失败：` | 整句模板 key `加载失败：{0}`（已有 key，TextTemplate.fill） |
| `pages/ScraperStorePage.ets:472` | `卸载刮削器包` | key `卸载刮削器包` |
| `pages/ScraperStorePage.ets:473` | `会从 Stash 删除「` | 整句模板 key `会从 Stash 删除「{0}」的所有刮削器文件，之后刮削页里就不再有它。` |
| `pages/ScraperStorePage.ets:473` | `」的所有刮削器文件，之后刮削页里就不再有它。` | 整句模板 key `会从 Stash 删除「{0}」的所有刮削器文件，之后刮削页里就不再有它。` |
| `pages/ScraperStorePage.ets:474` | `取消` | key `取消` |
| `pages/ScraperStorePage.ets:476` | `卸载` | key `卸载` |
| `pages/ScraperStorePage.ets:646` | `刮削器安装` | key `刮削器安装`（原为硬编码，改为 L10n.translate） |
| `pages/ScraperStorePage.ets:647` | `已安装` | 整句模板 key `已安装 {0} 个 · 可用 {1} 个` |
| `pages/ScraperStorePage.ets:647` | ` 个 · 可用` | 整句模板 key `已安装 {0} 个 · 可用 {1} 个` |
| `pages/ScraperStorePage.ets:648` | ` 个` | 整句模板 key `已安装 {0} 个 · 可用 {1} 个` |
| `pages/ScraperStorePage.ets:666` | `index.yml 地址` | key `index.yml 地址` |
| `pages/ScraperStorePage.ets:678` | `官方源连不上时，换一个能访问的 index.yml 镜像地址` | key `官方源连不上时，换一个能访问的 index.yml 镜像地址` |
| `pages/ScraperStorePage.ets:689` | `重置` | key `重置` |
| `pages/ScraperStorePage.ets:703` | `搜索包名 / 刮削器 ID` | key `搜索包名 / 刮削器 ID` |
| `pages/ScraperStorePage.ets:735` | `匹配` | 整句模板 key `匹配 {0} 个，只显示前 {1} 个：输入关键字缩小范围` |
| `pages/ScraperStorePage.ets:735` | ` 个，只显示前` | 整句模板 key `匹配 {0} 个，只显示前 {1} 个：输入关键字缩小范围` |
| `pages/ScraperStorePage.ets:736` | ` 个：输入关键字缩小范围` | 整句模板 key `匹配 {0} 个，只显示前 {1} 个：输入关键字缩小范围` |

### 清单 A 之外的整句模板 / 标点修复（非硬编码中文，但本轮同一批改动）

| 基线 文件:行号 | 原写法 | 现在 |
|---|---|---|
| `pages/ScraperStorePage.ets:392,420,459` | `L10n.translate('已提交') + '（#' + job + '），' + L10n.translate('等待完成…')` | TextTemplate.fill(L10n.translate('已提交（#{0}），等待完成…'), [job])；EN `Submitted (#{0}), waiting…` / JA `送信済み（#{0}）、完了待ち…` |
| `pages/ScraperStorePage.ets:242` | `return '加载失败：' + raw` | TextTemplate.fill(L10n.translate('加载失败：{0}'), [raw]) |
| `pages/DiagnosticsPage.ets:239` | `L10n.translate('最近失败') + '：' + s.lastFailure` | TextTemplate.fill(L10n.translate('最近失败：{0}'), [s.lastFailure])；EN `Last failure: {0}` / JA `直近の失敗：{0}` |
| `pages/DiagnosticsPage.ets:219` | `s.count.toString() + ' ' + L10n.translate('次')` | TextTemplate.fill(L10n.translate('{0} 次'), [s.count.toString()]) |
| `pages/DiagnosticsPage.ets:346` | `p.kind + (retryable ? ' · ' + L10n.translate('可重试') : '') + '：' + p.error` | probeErrorText(p)：TextTemplate.fill(L10n.translate('{0}：{1}'), [kind, p.error]) |
| `pages/DiagnosticsPage.ets:370-371` | `totalRequests + ' ' + L10n.translate('次') + ' · ' + L10n.translate('失败') + ' ' + failedRequests` | TextTemplate.fill(L10n.translate('共 {0} 次 · 失败 {1}'), [total, failed]) |
| `pages/SceneFilterPage.ets:142` | `L10n.translate('已保存') + '「' + name + '」'` | TextTemplate.fill(L10n.translate('已保存「{0}」'), [name]) |
| `pages/SceneFilterPage.ets:144` | `L10n.translate('操作失败') + '：' + (e as Error).message` | TextTemplate.fill(L10n.translate('操作失败：{0}'), [(e as Error).message]) |

## 清单 B：本轮未清的剩余硬编码中文（1745 处，按文件分组）

说明：下列每条均为当前分支 `entry/src/main/ets/` 的**当前行号**与解码后的字符串内容（换行显示为 `\n`）。这只是同一口径扫描出的原始清单，不含优先级判断；后续可按文件分批迁到 `L10n.translate` / `L10nKeys`，并在 `tools/gen-l10n-used-keys.py --check` 与单测通过后合入。

### `pages/SceneDetailPage.ets`（237 处）

- `pages/SceneDetailPage.ets:169` — `加载失败：`
- `pages/SceneDetailPage.ets:194` — `刷新失败：`
- `pages/SceneDetailPage.ets:210` — `已刷新`
- `pages/SceneDetailPage.ets:212` — `刷新失败：这条已不存在`
- `pages/SceneDetailPage.ets:215` — `刷新失败：`
- `pages/SceneDetailPage.ets:288` — `有`
- `pages/SceneDetailPage.ets:332` — `音频`
- `pages/SceneDetailPage.ets:368` — ` 岁`
- `pages/SceneDetailPage.ets:379` — `已标记整理`
- `pages/SceneDetailPage.ets:379` — `已取消整理`
- `pages/SceneDetailPage.ets:382` — `操作失败：`
- `pages/SceneDetailPage.ets:392` — `已标记已看`
- `pages/SceneDetailPage.ets:394` — `操作失败：`
- `pages/SceneDetailPage.ets:405` — `已清除观看记录`
- `pages/SceneDetailPage.ets:407` — `操作失败：`
- `pages/SceneDetailPage.ets:416` — `已提交生成封面`
- `pages/SceneDetailPage.ets:418` — `操作失败：`
- `pages/SceneDetailPage.ets:425` — `删除短片`
- `pages/SceneDetailPage.ets:426` — `将从资料库移除这条记录，视频文件保留。确定继续？`
- `pages/SceneDetailPage.ets:428` — `取消`
- `pages/SceneDetailPage.ets:433` — `删除`
- `pages/SceneDetailPage.ets:446` — `已删除`
- `pages/SceneDetailPage.ets:450` — `删除失败：`
- `pages/SceneDetailPage.ets:458` — `评分失败：`
- `pages/SceneDetailPage.ets:538` — `保存失败：`
- `pages/SceneDetailPage.ets:558` — `已保存`
- `pages/SceneDetailPage.ets:561` — `字段已保存，集合保存失败：`
- `pages/SceneDetailPage.ets:561` — `字段已保存，但集合关联保存失败`
- `pages/SceneDetailPage.ets:606` — `加载失败：`
- `pages/SceneDetailPage.ets:707` — `加载集合失败：`
- `pages/SceneDetailPage.ets:749` — `加载列表失败：`
- `pages/SceneDetailPage.ets:771` — `读取 BOX 配置失败：`
- `pages/SceneDetailPage.ets:776` — `服务端没有配置 BOX 源`
- `pages/SceneDetailPage.ets:859` — `请先选择一个 BOX 源`
- `pages/SceneDetailPage.ets:863` — `请先选择一个 BOX 源`
- `pages/SceneDetailPage.ets:871` — `正在智能刮削（自动尝试`
- `pages/SceneDetailPage.ets:871` — ` 个源）…`
- `pages/SceneDetailPage.ets:886` — `智能选择未找到结果：请检查短片/演员信息或手动选源`
- `pages/SceneDetailPage.ets:892` — `正在用`
- `pages/SceneDetailPage.ets:892` — ` 刮削…`
- `pages/SceneDetailPage.ets:900` — `没有找到候选：换一个源，或确认短片信息（番号/标题）再试`
- `pages/SceneDetailPage.ets:913` — `这个 BOX 源不支持按短片刮削：换一个源再试。`
- `pages/SceneDetailPage.ets:916` — `BOX 源拒绝访问（403）：检查服务端该源的 API Key 是否有效。`
- `pages/SceneDetailPage.ets:919` — `BOX 源没找到这条短片（404）：换一个源再试。`
- `pages/SceneDetailPage.ets:921` — `超时`
- `pages/SceneDetailPage.ets:922` — `刮削超时：BOX 源响应太慢，稍后重试或换一个源。`
- `pages/SceneDetailPage.ets:925` — `刮削器返回了空结果，换一个源试试。`
- `pages/SceneDetailPage.ets:927` — `刮削失败：`
- `pages/SceneDetailPage.ets:933` — `智能选择未找到结果：请检查短片/演员信息或手动选源`
- `pages/SceneDetailPage.ets:935` — ` 个源均失败`
- `pages/SceneDetailPage.ets:949` — `（无标题）`
- `pages/SceneDetailPage.ets:1094` — `写回失败：读取当前短片失败（可能已不存在）`
- `pages/SceneDetailPage.ets:1156` — `写回失败：基础字段写回失败（服务端未返回 id）`
- `pages/SceneDetailPage.ets:1226` — `关联字段写回失败（服务端未返回 id），基础字段已写入`
- `pages/SceneDetailPage.ets:1230` — `写回成功`
- `pages/SceneDetailPage.ets:1232` — ` 个名字库里没有`
- `pages/SceneDetailPage.ets:1235` — ` 个查询失败（可重试）`
- `pages/SceneDetailPage.ets:1239` — `有`
- `pages/SceneDetailPage.ets:1239` — ` 个名字查询失败，可再点一次写回重试`
- `pages/SceneDetailPage.ets:1243` — `写回失败：`
- `pages/SceneDetailPage.ets:1291` — `已跳过，可换一个源再刮`
- `pages/SceneDetailPage.ets:1297` — `清除刮削数据`
- `pages/SceneDetailPage.ets:1298` — `会清空这条的标题、简介、日期、番号、导演、URL、工作室、演员、标签。\n文件本身不受影响。`
- `pages/SceneDetailPage.ets:1299` — `取消`
- `pages/SceneDetailPage.ets:1301` — `清除`
- `pages/SceneDetailPage.ets:1321` — `已清除刮削数据`
- `pages/SceneDetailPage.ets:1324` — `清除失败`
- `pages/SceneDetailPage.ets:1327` — `清除失败：`
- `pages/SceneDetailPage.ets:1342` — `操作失败：服务端未返回结果`
- `pages/SceneDetailPage.ets:1352` — `已收藏`
- `pages/SceneDetailPage.ets:1352` — `（已自动创建 FAVORITE 标签）`
- `pages/SceneDetailPage.ets:1353` — `已取消收藏`
- `pages/SceneDetailPage.ets:1360` — `操作失败：`
- `pages/SceneDetailPage.ets:1374` — `确认合并`
- `pages/SceneDetailPage.ets:1375` — `会与「`
- `pages/SceneDetailPage.ets:1375` — `（无标题）`
- `pages/SceneDetailPage.ets:1376` — `」合并：刮削更完整的那条留作主文件，另一条随后被删除。此操作不可撤销。`
- `pages/SceneDetailPage.ets:1378` — `取消`
- `pages/SceneDetailPage.ets:1383` — `合并`
- `pages/SceneDetailPage.ets:1474` — `已合并，已刮削的这条作为主文件`
- `pages/SceneDetailPage.ets:1479` — `已合并到：`
- `pages/SceneDetailPage.ets:1485` — `合并失败：`
- `pages/SceneDetailPage.ets:1501` — `已设为主文件`
- `pages/SceneDetailPage.ets:1503` — `设置失败：服务端未返回 id`
- `pages/SceneDetailPage.ets:1506` — `设置失败：`
- `pages/SceneDetailPage.ets:1531` — `已收藏`
- `pages/SceneDetailPage.ets:1531` — `收藏`
- `pages/SceneDetailPage.ets:1601` — `按名称 / URL 刮削`
- `pages/SceneDetailPage.ets:1603` — `Fantia 刮削`
- `pages/SceneDetailPage.ets:1626` — `刮削中…`
- `pages/SceneDetailPage.ets:1626` — `刮削`
- `pages/SceneDetailPage.ets:1662` — `编辑短片`
- `pages/SceneDetailPage.ets:1665` — `标题`
- `pages/SceneDetailPage.ets:1666` — `标题`
- `pages/SceneDetailPage.ets:1675` — `日期`
- `pages/SceneDetailPage.ets:1687` — `编号`
- `pages/SceneDetailPage.ets:1688` — `如 ABC-123`
- `pages/SceneDetailPage.ets:1700` — `导演`
- `pages/SceneDetailPage.ets:1701` — `导演`
- `pages/SceneDetailPage.ets:1714` — `详情`
- `pages/SceneDetailPage.ets:1715` — `简介 / 备注`
- `pages/SceneDetailPage.ets:1725` — `已整理`
- `pages/SceneDetailPage.ets:1735` — `工作室`
- `pages/SceneDetailPage.ets:1765` — `选择`
- `pages/SceneDetailPage.ets:1777` — `新建`
- `pages/SceneDetailPage.ets:1787` — `演员 (`
- `pages/SceneDetailPage.ets:1813` — `选择`
- `pages/SceneDetailPage.ets:1825` — `新建`
- `pages/SceneDetailPage.ets:1835` — `标签 (`
- `pages/SceneDetailPage.ets:1861` — `选择`
- `pages/SceneDetailPage.ets:1873` — `新建`
- `pages/SceneDetailPage.ets:1883` — `集合 (`
- `pages/SceneDetailPage.ets:1910` — `+ 添加`
- `pages/SceneDetailPage.ets:1920` — `URL（每行一个）`
- `pages/SceneDetailPage.ets:1948` — `取消`
- `pages/SceneDetailPage.ets:1963` — `保存中…`
- `pages/SceneDetailPage.ets:1963` — `保存`
- `pages/SceneDetailPage.ets:1997` — `请输入名称`
- `pages/SceneDetailPage.ets:2009` — `已新建工作室：`
- `pages/SceneDetailPage.ets:2012` — `新建工作室失败`
- `pages/SceneDetailPage.ets:2022` — `已新建演员：`
- `pages/SceneDetailPage.ets:2025` — `新建演员失败`
- `pages/SceneDetailPage.ets:2035` — `已新建标签：`
- `pages/SceneDetailPage.ets:2038` — `新建标签失败`
- `pages/SceneDetailPage.ets:2042` — `新建失败：`
- `pages/SceneDetailPage.ets:2051` — `新建工作室`
- `pages/SceneDetailPage.ets:2051` — `新建演员`
- `pages/SceneDetailPage.ets:2051` — `新建标签`
- `pages/SceneDetailPage.ets:2060` — `关闭`
- `pages/SceneDetailPage.ets:2067` — `输入名称`
- `pages/SceneDetailPage.ets:2081` — `创建中…`
- `pages/SceneDetailPage.ets:2081` — `创建`
- `pages/SceneDetailPage.ets:2099` — `选择工作室`
- `pages/SceneDetailPage.ets:2099` — `选择演员`
- `pages/SceneDetailPage.ets:2099` — `选择标签`
- `pages/SceneDetailPage.ets:2110` — `关闭`
- `pages/SceneDetailPage.ets:2117` — `搜索名称`
- `pages/SceneDetailPage.ets:2131` — `搜索`
- `pages/SceneDetailPage.ets:2143` — `加载中…`
- `pages/SceneDetailPage.ets:2156` — `选择`
- `pages/SceneDetailPage.ets:2175` — `选择集合（`
- `pages/SceneDetailPage.ets:2185` — `关闭`
- `pages/SceneDetailPage.ets:2192` — `搜索集合名称`
- `pages/SceneDetailPage.ets:2206` — `搜索`
- `pages/SceneDetailPage.ets:2218` — `加载中…`
- `pages/SceneDetailPage.ets:2222` — `没有匹配的集合`
- `pages/SceneDetailPage.ets:2226` — `（无名称）`
- `pages/SceneDetailPage.ets:2231` — `已选`
- `pages/SceneDetailPage.ets:2240` — `选择`
- `pages/SceneDetailPage.ets:2259` — `合并到另一条短片`
- `pages/SceneDetailPage.ets:2261` — `当前这条会并入你选中的目标，播放记录与 O 计数一起带过去`
- `pages/SceneDetailPage.ets:2265` — `搜索标题 / 编号`
- `pages/SceneDetailPage.ets:2279` — `搜索`
- `pages/SceneDetailPage.ets:2291` — `加载中…`
- `pages/SceneDetailPage.ets:2295` — `没有可选短片`
- `pages/SceneDetailPage.ets:2303` — `（无标题）`
- `pages/SceneDetailPage.ets:2314` — `选它`
- `pages/SceneDetailPage.ets:2329` — `取消`
- `pages/SceneDetailPage.ets:2346` — `BOX 刮削`
- `pages/SceneDetailPage.ets:2348` — `选择 BOX 源后点「开始刮削」，或选「智能」自动尝试所有源；从候选中挑一条手动写回。标题、简介、日期、URL 只补空缺，已有内容不覆盖。`
- `pages/SceneDetailPage.ets:2354` — `允许新建工作室 / 演员 / 标签`
- `pages/SceneDetailPage.ets:2377` — `智能`
- `pages/SceneDetailPage.ets:2421` — `正在刮削…`
- `pages/SceneDetailPage.ets:2421` — `智能刮削`
- `pages/SceneDetailPage.ets:2421` — `开始刮削`
- `pages/SceneDetailPage.ets:2442` — `重试`
- `pages/SceneDetailPage.ets:2465` — `取消`
- `pages/SceneDetailPage.ets:2517` — `来源：`
- `pages/SceneDetailPage.ets:2541` — `选择要写回的字段（只补空缺，不覆盖已有内容）`
- `pages/SceneDetailPage.ets:2543` — `标题`
- `pages/SceneDetailPage.ets:2544` — `详情`
- `pages/SceneDetailPage.ets:2545` — `日期`
- `pages/SceneDetailPage.ets:2547` — `工作室`
- `pages/SceneDetailPage.ets:2548` — `演员`
- `pages/SceneDetailPage.ets:2549` — `标签`
- `pages/SceneDetailPage.ets:2560` — `写回中…`
- `pages/SceneDetailPage.ets:2560` — `写回`
- `pages/SceneDetailPage.ets:2573` — `都不是，跳过`
- `pages/SceneDetailPage.ets:2675` — `没有可用浏览器，网址已复制`
- `pages/SceneDetailPage.ets:2678` — `打开链接失败：`
- `pages/SceneDetailPage.ets:2685` — `没有可复制的内容`
- `pages/SceneDetailPage.ets:2692` — `已复制：`
- `pages/SceneDetailPage.ets:2694` — `复制失败：`
- `pages/SceneDetailPage.ets:2697` — `复制失败：`
- `pages/SceneDetailPage.ets:2833` — `下拉刷新详情`
- `pages/SceneDetailPage.ets:2838` — `（无标题）`
- `pages/SceneDetailPage.ets:2846` — `刮削中…`
- `pages/SceneDetailPage.ets:2852` — `编辑中`
- `pages/SceneDetailPage.ets:2852` — `编辑`
- `pages/SceneDetailPage.ets:2859` — `合并中`
- `pages/SceneDetailPage.ets:2859` — `合并`
- `pages/SceneDetailPage.ets:2866` — `删除`
- `pages/SceneDetailPage.ets:2888` — `基本情報`
- `pages/SceneDetailPage.ets:2889` — `日期`
- `pages/SceneDetailPage.ets:2891` — `番号`
- `pages/SceneDetailPage.ets:2894` — `导演`
- `pages/SceneDetailPage.ets:2896` — `字幕`
- `pages/SceneDetailPage.ets:2897` — `O 计数`
- `pages/SceneDetailPage.ets:2898` — `已看次数`
- `pages/SceneDetailPage.ets:2899` — `分辨率`
- `pages/SceneDetailPage.ets:2900` — `时长`
- `pages/SceneDetailPage.ets:2901` — `整理`
- `pages/SceneDetailPage.ets:2901` — `已整理`
- `pages/SceneDetailPage.ets:2901` — `未整理`
- `pages/SceneDetailPage.ets:2902` — `创建时间`
- `pages/SceneDetailPage.ets:2903` — `修改时间`
- `pages/SceneDetailPage.ets:2905` — `评分`
- `pages/SceneDetailPage.ets:2920` — `清除刮削`
- `pages/SceneDetailPage.ets:2924` — `已整理`
- `pages/SceneDetailPage.ets:2924` — `整理`
- `pages/SceneDetailPage.ets:2928` — `封面`
- `pages/SceneDetailPage.ets:2942` — `工作室`
- `pages/SceneDetailPage.ets:2944` — `未知工作室`
- `pages/SceneDetailPage.ets:2971` — `所属集合 (`
- `pages/SceneDetailPage.ets:2999` — `演员 (`
- `pages/SceneDetailPage.ets:2999` — ` · 拍摄时年龄`
- `pages/SceneDetailPage.ets:3001` — `没有演员信息`
- `pages/SceneDetailPage.ets:3035` — `标签 (`
- `pages/SceneDetailPage.ets:3087` — `文件（`
- `pages/SceneDetailPage.ets:3087` — ` 个）`
- `pages/SceneDetailPage.ets:3088` — `文件`
- `pages/SceneDetailPage.ets:3090` — `该条目合并了多个文件`
- `pages/SceneDetailPage.ets:3097` — `主`
- `pages/SceneDetailPage.ets:3111` — `设为主文件`
- `pages/SceneDetailPage.ets:3115` — `复制`
- `pages/SceneDetailPage.ets:3140` — `修改时间`
- `pages/SceneDetailPage.ets:3163` — `文件夹`
- `pages/SceneDetailPage.ets:3173` — `复制`
- `pages/SceneDetailPage.ets:3185` — `路径`
- `pages/SceneDetailPage.ets:3186` — `大小`
- `pages/SceneDetailPage.ets:3187` — `时长`
- `pages/SceneDetailPage.ets:3188` — `修改时间`
- `pages/SceneDetailPage.ets:3190` — `编码`
- `pages/SceneDetailPage.ets:3200` — `文件名`
- `pages/SceneDetailPage.ets:3207` — `复制`
- `pages/SceneDetailPage.ets:3212` — `文件夹`
- `pages/SceneDetailPage.ets:3219` — `复制`

### `pages/PerformerDetailPage.ets`（149 处）

- `pages/PerformerDetailPage.ets:145` — `缺少演员参数，已返回`
- `pages/PerformerDetailPage.ets:183` — `加载失败：`
- `pages/PerformerDetailPage.ets:225` — `刷新失败：`
- `pages/PerformerDetailPage.ets:242` — `参演短片 (`
- `pages/PerformerDetailPage.ets:242` — `) · 搜索「`
- `pages/PerformerDetailPage.ets:244` — `参演短片 (`
- `pages/PerformerDetailPage.ets:276` — `搜索短片名`
- `pages/PerformerDetailPage.ets:377` — `没有可用的浏览器：`
- `pages/PerformerDetailPage.ets:380` — `打开链接失败：`
- `pages/PerformerDetailPage.ets:418` — `不修改`
- `pages/PerformerDetailPage.ets:419` — `女`
- `pages/PerformerDetailPage.ets:420` — `男`
- `pages/PerformerDetailPage.ets:421` — `跨性别女`
- `pages/PerformerDetailPage.ets:422` — `跨性别男`
- `pages/PerformerDetailPage.ets:423` — `间性`
- `pages/PerformerDetailPage.ets:424` — `非二元`
- `pages/PerformerDetailPage.ets:434` — `请选择`
- `pages/PerformerDetailPage.ets:452` — `清空`
- `pages/PerformerDetailPage.ets:507` — `姓名不能为空`
- `pages/PerformerDetailPage.ets:537` — `已保存`
- `pages/PerformerDetailPage.ets:544` — `保存失败：`
- `pages/PerformerDetailPage.ets:572` — `加载列表失败：`
- `pages/PerformerDetailPage.ets:618` — `保留项不能同时作为并入项`
- `pages/PerformerDetailPage.ets:659` — `请先选择要保留的演员`
- `pages/PerformerDetailPage.ets:663` — `请至少选择 1 个要并入的演员`
- `pages/PerformerDetailPage.ets:682` — `已合并到：`
- `pages/PerformerDetailPage.ets:686` — `合并失败：`
- `pages/PerformerDetailPage.ets:723` — `享年`
- `pages/PerformerDetailPage.ets:723` — ` 岁`
- `pages/PerformerDetailPage.ets:734` — ` 岁`
- `pages/PerformerDetailPage.ets:806` — `按名称刮削`
- `pages/PerformerDetailPage.ets:808` — `按 URL 刮削`
- `pages/PerformerDetailPage.ets:829` — `刮削`
- `pages/PerformerDetailPage.ets:880` — `编辑演员资料`
- `pages/PerformerDetailPage.ets:882` — `保存中…`
- `pages/PerformerDetailPage.ets:894` — `姓名 *`
- `pages/PerformerDetailPage.ets:895` — `姓名`
- `pages/PerformerDetailPage.ets:904` — `消歧义`
- `pages/PerformerDetailPage.ets:905` — `用于区分同名演员`
- `pages/PerformerDetailPage.ets:915` — `性别`
- `pages/PerformerDetailPage.ets:936` — `生日`
- `pages/PerformerDetailPage.ets:946` — `逝世日期`
- `pages/PerformerDetailPage.ets:956` — `国家 / 地区`
- `pages/PerformerDetailPage.ets:975` — `种族`
- `pages/PerformerDetailPage.ets:994` — `发色`
- `pages/PerformerDetailPage.ets:1013` — `瞳色`
- `pages/PerformerDetailPage.ets:1034` — `身高 (cm)`
- `pages/PerformerDetailPage.ets:1035` — `如 165`
- `pages/PerformerDetailPage.ets:1048` — `体重 (kg)`
- `pages/PerformerDetailPage.ets:1049` — `如 50`
- `pages/PerformerDetailPage.ets:1063` — `三围`
- `pages/PerformerDetailPage.ets:1064` — `如 90-60-90`
- `pages/PerformerDetailPage.ets:1073` — `胸部`
- `pages/PerformerDetailPage.ets:1092` — `纹身`
- `pages/PerformerDetailPage.ets:1093` — `纹身描述`
- `pages/PerformerDetailPage.ets:1102` — `穿孔`
- `pages/PerformerDetailPage.ets:1103` — `穿孔描述`
- `pages/PerformerDetailPage.ets:1114` — `出道年份`
- `pages/PerformerDetailPage.ets:1127` — `引退年份`
- `pages/PerformerDetailPage.ets:1141` — `别名（每行一个）`
- `pages/PerformerDetailPage.ets:1142` — `每行一个别名`
- `pages/PerformerDetailPage.ets:1151` — `URL（每行一个）`
- `pages/PerformerDetailPage.ets:1161` — `简介`
- `pages/PerformerDetailPage.ets:1162` — `简介 / 备注`
- `pages/PerformerDetailPage.ets:1180` — `取消`
- `pages/PerformerDetailPage.ets:1195` — `保存中…`
- `pages/PerformerDetailPage.ets:1195` — `保存`
- `pages/PerformerDetailPage.ets:1215` — `合并演员`
- `pages/PerformerDetailPage.ets:1224` — `取消`
- `pages/PerformerDetailPage.ets:1232` — `第 1 步 / 3：选择要「保留」的演员（合并后的数据以它为准）`
- `pages/PerformerDetailPage.ets:1234` — `第 2 步 / 3：勾选要「并入」保留项的演员（可多选）`
- `pages/PerformerDetailPage.ets:1235` — `第 3 步 / 3：确认合并`
- `pages/PerformerDetailPage.ets:1240` — `提示：当前页的演员（`
- `pages/PerformerDetailPage.ets:1240` — `）也可以作为保留项`
- `pages/PerformerDetailPage.ets:1253` — `搜索演员姓名`
- `pages/PerformerDetailPage.ets:1267` — `搜索`
- `pages/PerformerDetailPage.ets:1279` — `加载中…`
- `pages/PerformerDetailPage.ets:1284` — `没有可选演员`
- `pages/PerformerDetailPage.ets:1287` — `没有其他演员可选`
- `pages/PerformerDetailPage.ets:1306` — `当前演员 ·`
- `pages/PerformerDetailPage.ets:1306` — ` 部`
- `pages/PerformerDetailPage.ets:1319` — `保留它`
- `pages/PerformerDetailPage.ets:1334` — `保留：`
- `pages/PerformerDetailPage.ets:1343` — `重选`
- `pages/PerformerDetailPage.ets:1349` — `已选并入`
- `pages/PerformerDetailPage.ets:1349` — ` 个`
- `pages/PerformerDetailPage.ets:1370` — ` 部`
- `pages/PerformerDetailPage.ets:1396` — `上一步`
- `pages/PerformerDetailPage.ets:1411` — `下一步`
- `pages/PerformerDetailPage.ets:1426` — `确认合并`
- `pages/PerformerDetailPage.ets:1429` — `保留：`
- `pages/PerformerDetailPage.ets:1433` — `并入（`
- `pages/PerformerDetailPage.ets:1433` — ` 个）：`
- `pages/PerformerDetailPage.ets:1437` — `并入的演员会被删除，其短片 / 图片 / 标签会转到保留项。此操作不可撤销。`
- `pages/PerformerDetailPage.ets:1454` — `返回修改`
- `pages/PerformerDetailPage.ets:1469` — `合并中…`
- `pages/PerformerDetailPage.ets:1469` — `确认合并`
- `pages/PerformerDetailPage.ets:1522` — `别名 (`
- `pages/PerformerDetailPage.ets:1549` — `身体数据`
- `pages/PerformerDetailPage.ets:1553` — `身高`
- `pages/PerformerDetailPage.ets:1554` — `体重`
- `pages/PerformerDetailPage.ets:1555` — `三围`
- `pages/PerformerDetailPage.ets:1556` — `胸部`
- `pages/PerformerDetailPage.ets:1557` — `发色`
- `pages/PerformerDetailPage.ets:1558` — `瞳色`
- `pages/PerformerDetailPage.ets:1559` — `纹身`
- `pages/PerformerDetailPage.ets:1560` — `穿孔`
- `pages/PerformerDetailPage.ets:1573` — `职业`
- `pages/PerformerDetailPage.ets:1577` — `出道`
- `pages/PerformerDetailPage.ets:1578` — `引退`
- `pages/PerformerDetailPage.ets:1579` — `短片`
- `pages/PerformerDetailPage.ets:1579` — ` 部`
- `pages/PerformerDetailPage.ets:1580` — `图片`
- `pages/PerformerDetailPage.ets:1580` — ` 张`
- `pages/PerformerDetailPage.ets:1581` — `画廊`
- `pages/PerformerDetailPage.ets:1581` — ` 个`
- `pages/PerformerDetailPage.ets:1582` — `集合`
- `pages/PerformerDetailPage.ets:1582` — ` 个`
- `pages/PerformerDetailPage.ets:1583` — `射精`
- `pages/PerformerDetailPage.ets:1583` — ` 次`
- `pages/PerformerDetailPage.ets:1584` — `评分`
- `pages/PerformerDetailPage.ets:1598` — `链接 (`
- `pages/PerformerDetailPage.ets:1603` — `没有链接`
- `pages/PerformerDetailPage.ets:1640` — `短片`
- `pages/PerformerDetailPage.ets:1641` — `图片`
- `pages/PerformerDetailPage.ets:1642` — `画廊`
- `pages/PerformerDetailPage.ets:1643` — `集合`
- `pages/PerformerDetailPage.ets:1644` — `射精`
- `pages/PerformerDetailPage.ets:1658` — `逝世`
- `pages/PerformerDetailPage.ets:1690` — `（无名）`
- `pages/PerformerDetailPage.ets:1717` — ` 部作品`
- `pages/PerformerDetailPage.ets:1799` — `女`
- `pages/PerformerDetailPage.ets:1802` — `男`
- `pages/PerformerDetailPage.ets:1805` — `跨性别女`
- `pages/PerformerDetailPage.ets:1808` — `跨性别男`
- `pages/PerformerDetailPage.ets:1810` — `其他`
- `pages/PerformerDetailPage.ets:1827` — `评分`
- `pages/PerformerDetailPage.ets:1879` — `字幕`
- `pages/PerformerDetailPage.ets:1890` — `（无标题）`
- `pages/PerformerDetailPage.ets:1980` — ` 部作品`
- `pages/PerformerDetailPage.ets:2023` — `编辑中`
- `pages/PerformerDetailPage.ets:2023` — `编辑资料`
- `pages/PerformerDetailPage.ets:2030` — `合并中`
- `pages/PerformerDetailPage.ets:2030` — `合并`
- `pages/PerformerDetailPage.ets:2058` — `简介`
- `pages/PerformerDetailPage.ets:2081` — `标签`
- `pages/PerformerDetailPage.ets:2118` — `没有匹配「`
- `pages/PerformerDetailPage.ets:2118` — `」的作品`
- `pages/PerformerDetailPage.ets:2137` — `加载中…`

### `common/PerformerMetadata.ets`（108 处）

- `common/PerformerMetadata.ets:13` — `日本`
- `common/PerformerMetadata.ets:13` — `中国大陆`
- `common/PerformerMetadata.ets:14` — `中国台湾`
- `common/PerformerMetadata.ets:14` — `中国香港`
- `common/PerformerMetadata.ets:15` — `中国澳门`
- `common/PerformerMetadata.ets:15` — `韩国`
- `common/PerformerMetadata.ets:16` — `朝鲜`
- `common/PerformerMetadata.ets:16` — `美国`
- `common/PerformerMetadata.ets:17` — `加拿大`
- `common/PerformerMetadata.ets:17` — `墨西哥`
- `common/PerformerMetadata.ets:18` — `巴西`
- `common/PerformerMetadata.ets:18` — `阿根廷`
- `common/PerformerMetadata.ets:19` — `智利`
- `common/PerformerMetadata.ets:19` — `哥伦比亚`
- `common/PerformerMetadata.ets:20` — `秘鲁`
- `common/PerformerMetadata.ets:20` — `委内瑞拉`
- `common/PerformerMetadata.ets:21` — `英国`
- `common/PerformerMetadata.ets:21` — `爱尔兰`
- `common/PerformerMetadata.ets:22` — `法国`
- `common/PerformerMetadata.ets:22` — `德国`
- `common/PerformerMetadata.ets:23` — `意大利`
- `common/PerformerMetadata.ets:23` — `西班牙`
- `common/PerformerMetadata.ets:24` — `葡萄牙`
- `common/PerformerMetadata.ets:24` — `荷兰`
- `common/PerformerMetadata.ets:25` — `比利时`
- `common/PerformerMetadata.ets:25` — `卢森堡`
- `common/PerformerMetadata.ets:26` — `瑞士`
- `common/PerformerMetadata.ets:26` — `奥地利`
- `common/PerformerMetadata.ets:27` — `丹麦`
- `common/PerformerMetadata.ets:27` — `瑞典`
- `common/PerformerMetadata.ets:28` — `挪威`
- `common/PerformerMetadata.ets:28` — `芬兰`
- `common/PerformerMetadata.ets:29` — `冰岛`
- `common/PerformerMetadata.ets:29` — `波兰`
- `common/PerformerMetadata.ets:30` — `捷克`
- `common/PerformerMetadata.ets:30` — `斯洛伐克`
- `common/PerformerMetadata.ets:31` — `匈牙利`
- `common/PerformerMetadata.ets:31` — `罗马尼亚`
- `common/PerformerMetadata.ets:32` — `保加利亚`
- `common/PerformerMetadata.ets:32` — `希腊`
- `common/PerformerMetadata.ets:33` — `爱沙尼亚`
- `common/PerformerMetadata.ets:33` — `拉脱维亚`
- `common/PerformerMetadata.ets:34` — `立陶宛`
- `common/PerformerMetadata.ets:34` — `乌克兰`
- `common/PerformerMetadata.ets:35` — `俄罗斯`
- `common/PerformerMetadata.ets:35` — `白俄罗斯`
- `common/PerformerMetadata.ets:36` — `塞尔维亚`
- `common/PerformerMetadata.ets:36` — `克罗地亚`
- `common/PerformerMetadata.ets:37` — `斯洛文尼亚`
- `common/PerformerMetadata.ets:37` — `土耳其`
- `common/PerformerMetadata.ets:38` — `以色列`
- `common/PerformerMetadata.ets:38` — `印度`
- `common/PerformerMetadata.ets:39` — `泰国`
- `common/PerformerMetadata.ets:39` — `越南`
- `common/PerformerMetadata.ets:40` — `菲律宾`
- `common/PerformerMetadata.ets:40` — `印度尼西亚`
- `common/PerformerMetadata.ets:41` — `马来西亚`
- `common/PerformerMetadata.ets:41` — `新加坡`
- `common/PerformerMetadata.ets:42` — `澳大利亚`
- `common/PerformerMetadata.ets:42` — `新西兰`
- `common/PerformerMetadata.ets:43` — `南非`
- `common/PerformerMetadata.ets:43` — `埃及`
- `common/PerformerMetadata.ets:47` — `黑色`
- `common/PerformerMetadata.ets:47` — `深褐色`
- `common/PerformerMetadata.ets:48` — `棕色`
- `common/PerformerMetadata.ets:48` — `深棕色`
- `common/PerformerMetadata.ets:49` — `浅棕色`
- `common/PerformerMetadata.ets:49` — `金色`
- `common/PerformerMetadata.ets:50` — `红棕色`
- `common/PerformerMetadata.ets:50` — `红色`
- `common/PerformerMetadata.ets:51` — `灰色`
- `common/PerformerMetadata.ets:51` — `灰色`
- `common/PerformerMetadata.ets:52` — `白色`
- `common/PerformerMetadata.ets:52` — `粉色`
- `common/PerformerMetadata.ets:53` — `蓝色`
- `common/PerformerMetadata.ets:53` — `紫色`
- `common/PerformerMetadata.ets:54` — `绿色`
- `common/PerformerMetadata.ets:54` — `多种颜色`
- `common/PerformerMetadata.ets:55` — `其他`
- `common/PerformerMetadata.ets:59` — `棕色`
- `common/PerformerMetadata.ets:59` — `黑色`
- `common/PerformerMetadata.ets:60` — `蓝色`
- `common/PerformerMetadata.ets:60` — `绿色`
- `common/PerformerMetadata.ets:61` — `淡褐色`
- `common/PerformerMetadata.ets:61` — `灰色`
- `common/PerformerMetadata.ets:62` — `灰色`
- `common/PerformerMetadata.ets:62` — `琥珀色`
- `common/PerformerMetadata.ets:63` — `紫色`
- `common/PerformerMetadata.ets:63` — `红色`
- `common/PerformerMetadata.ets:64` — `其他`
- `common/PerformerMetadata.ets:68` — `天然`
- `common/PerformerMetadata.ets:68` — `人工`
- `common/PerformerMetadata.ets:69` — `人工`
- `common/PerformerMetadata.ets:69` — `未知`
- `common/PerformerMetadata.ets:70` — `未知`
- `common/PerformerMetadata.ets:70` — `其他`
- `common/PerformerMetadata.ets:74` — `亚洲`
- `common/PerformerMetadata.ets:74` — `白人`
- `common/PerformerMetadata.ets:75` — `黑人`
- `common/PerformerMetadata.ets:75` — `拉丁`
- `common/PerformerMetadata.ets:76` — `拉丁`
- `common/PerformerMetadata.ets:76` — `拉丁`
- `common/PerformerMetadata.ets:77` — `混血`
- `common/PerformerMetadata.ets:77` — `中东`
- `common/PerformerMetadata.ets:78` — `印度`
- `common/PerformerMetadata.ets:78` — `原住民`
- `common/PerformerMetadata.ets:79` — `太平洋岛民`
- `common/PerformerMetadata.ets:95` — `日本`

### `pages/SceneListPage.ets`（106 处）

- `pages/SceneListPage.ets:111` — `添加时间`
- `pages/SceneListPage.ets:112` — `日期`
- `pages/SceneListPage.ets:113` — `标题`
- `pages/SceneListPage.ets:114` — `评分`
- `pages/SceneListPage.ets:115` — `时长`
- `pages/SceneListPage.ets:335` — `已刷新`
- `pages/SceneListPage.ets:430` — `未知工作室`
- `pages/SceneListPage.ets:504` — `字幕`
- `pages/SceneListPage.ets:529` — `（无标题）`
- `pages/SceneListPage.ets:610` — `批量加标签`
- `pages/SceneListPage.ets:613` — `批量加演员`
- `pages/SceneListPage.ets:616` — `批量设工作室`
- `pages/SceneListPage.ets:619` — `批量加集合`
- `pages/SceneListPage.ets:622` — `合并到`
- `pages/SceneListPage.ets:669` — `加载候选失败：`
- `pages/SceneListPage.ets:745` — `合并`
- `pages/SceneListPage.ets:745` — ` 条`
- `pages/SceneListPage.ets:749` — `已提交合并任务：`
- `pages/SceneListPage.ets:749` — ` 条`
- `pages/SceneListPage.ets:750` — `（主文件已改为刮削过的那条）`
- `pages/SceneListPage.ets:761` — `批量加标签`
- `pages/SceneListPage.ets:771` — `加标签`
- `pages/SceneListPage.ets:781` — `批量加演员`
- `pages/SceneListPage.ets:791` — `加演员`
- `pages/SceneListPage.ets:802` — `批量设工作室`
- `pages/SceneListPage.ets:806` — `设工作室`
- `pages/SceneListPage.ets:813` — `读取集合失败：`
- `pages/SceneListPage.ets:835` — `批量加集合`
- `pages/SceneListPage.ets:846` — `加集合`
- `pages/SceneListPage.ets:856` — `所选条目都已`
- `pages/SceneListPage.ets:856` — `，无需处理`
- `pages/SceneListPage.ets:858` — `已提交后台任务：`
- `pages/SceneListPage.ets:858` — ` 条`
- `pages/SceneListPage.ets:859` — `（跳过`
- `pages/SceneListPage.ets:859` — ` 条重复）`
- `pages/SceneListPage.ets:1013` — `已收藏`
- `pages/SceneListPage.ets:1013` — `收藏`
- `pages/SceneListPage.ets:1044` — `已`
- `pages/SceneListPage.ets:1044` — `收藏`
- `pages/SceneListPage.ets:1044` — `取消收藏`
- `pages/SceneListPage.ets:1044` — ` 条`
- `pages/SceneListPage.ets:1045` — `（已自动创建 FAVORITE 标签）`
- `pages/SceneListPage.ets:1046` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1048` — `操作失败：`
- `pages/SceneListPage.ets:1068` — `已设置评分：`
- `pages/SceneListPage.ets:1068` — ` 条`
- `pages/SceneListPage.ets:1069` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1071` — `设置评分失败：`
- `pages/SceneListPage.ets:1095` — `已标记整理：`
- `pages/SceneListPage.ets:1095` — `已取消整理：`
- `pages/SceneListPage.ets:1095` — ` 条`
- `pages/SceneListPage.ets:1096` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1098` — `修改整理状态失败：`
- `pages/SceneListPage.ets:1127` — `删除文件`
- `pages/SceneListPage.ets:1143` — `已删除`
- `pages/SceneListPage.ets:1143` — ` 条`
- `pages/SceneListPage.ets:1143` — `（含磁盘文件）`
- `pages/SceneListPage.ets:1143` — `（文件保留）`
- `pages/SceneListPage.ets:1144` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1146` — `删除失败：`
- `pages/SceneListPage.ets:1169` — `服务端没有返回导出文件`
- `pages/SceneListPage.ets:1175` — `已保存到：`
- `pages/SceneListPage.ets:1175` — `保存失败：`
- `pages/SceneListPage.ets:1177` — `导出失败：`
- `pages/SceneListPage.ets:1189` — `共`
- `pages/SceneListPage.ets:1189` — ` 部`
- `pages/SceneListPage.ets:1230` — `搜索标题 / 演员 / 标签 / 工作室`
- `pages/SceneListPage.ets:1294` — `↓ 降序`
- `pages/SceneListPage.ets:1294` — `↑ 升序`
- `pages/SceneListPage.ets:1313` — `筛选`
- `pages/SceneListPage.ets:1314` — `筛选 ·`
- `pages/SceneListPage.ets:1332` — `已选`
- `pages/SceneListPage.ets:1332` — `多选`
- `pages/SceneListPage.ets:1349` — `待整理 ·`
- `pages/SceneListPage.ets:1350` — ` · 共`
- `pages/SceneListPage.ets:1350` — ` 条`
- `pages/SceneListPage.ets:1355` — `清除`
- `pages/SceneListPage.ets:1399` — `下拉刷新列表`
- `pages/SceneListPage.ets:1411` — `加载中…`
- `pages/SceneListPage.ets:1466` — `全选`
- `pages/SceneListPage.ets:1469` — `取消选择`
- `pages/SceneListPage.ets:1476` — `评分`
- `pages/SceneListPage.ets:1479` — `整理`
- `pages/SceneListPage.ets:1482` — `标签`
- `pages/SceneListPage.ets:1485` — `演员`
- `pages/SceneListPage.ets:1488` — `工作室`
- `pages/SceneListPage.ets:1491` — `集合`
- `pages/SceneListPage.ets:1494` — `合并`
- `pages/SceneListPage.ets:1497` — `导出`
- `pages/SceneListPage.ets:1500` — `删除`
- `pages/SceneListPage.ets:1568` — `删除所选短片`
- `pages/SceneListPage.ets:1574` — `将删除`
- `pages/SceneListPage.ets:1574` — ` 条短片记录`
- `pages/SceneListPage.ets:1582` — `同时删除磁盘文件`
- `pages/SceneListPage.ets:1583` — `默认只删库内记录，文件留在磁盘上`
- `pages/SceneListPage.ets:1603` — `文件将被永久删除，无法恢复。请输入「删除文件」确认：`
- `pages/SceneListPage.ets:1609` — `删除文件`
- `pages/SceneListPage.ets:1633` — `取消`
- `pages/SceneListPage.ets:1646` — `删除（含文件）`
- `pages/SceneListPage.ets:1646` — `删除`
- `pages/SceneListPage.ets:1750` — `搜索`
- `pages/SceneListPage.ets:1771` — `加载中…`
- `pages/SceneListPage.ets:1812` — `已选`
- `pages/SceneListPage.ets:1816` — `取消`
- `pages/SceneListPage.ets:1826` — `合并`
- `pages/SceneListPage.ets:1826` — `应用`

### `pages/PerformerScrapePage.ets`（89 处）

- `pages/PerformerScrapePage.ets:330` — `未命名`
- `pages/PerformerScrapePage.ets:343` — `服务端没有支持「按名称刮削」的演员刮削器：先去「设置 → 刮削器安装」装一个社区包（Community），再回来重试。`
- `pages/PerformerScrapePage.ets:347` — `刮削器加载失败：`
- `pages/PerformerScrapePage.ets:361` — `这个刮削器不支持按名称搜索：把演员网页链接贴到「URL」模式再试。`
- `pages/PerformerScrapePage.ets:364` — `源站拒绝访问（403 反爬）。换一个刮削器试试。`
- `pages/PerformerScrapePage.ets:367` — `源站没找到该演员（404）。换个刮削器或改用「URL」模式。`
- `pages/PerformerScrapePage.ets:369` — `超时`
- `pages/PerformerScrapePage.ets:370` — `刮削超时：站点响应太慢，换一个刮削器或稍后重试。`
- `pages/PerformerScrapePage.ets:373` — `刮削器返回了空结果，换一个刮削器试试。`
- `pages/PerformerScrapePage.ets:375` — `刮削失败：`
- `pages/PerformerScrapePage.ets:446` — `智能选择未找到结果：请检查演员信息或手动选源`
- `pages/PerformerScrapePage.ets:448` — ` 个源均失败`
- `pages/PerformerScrapePage.ets:460` — `请输入演员网页 URL`
- `pages/PerformerScrapePage.ets:460` — `请输入演员名称`
- `pages/PerformerScrapePage.ets:465` — `服务端没有可用的演员刮削器：先去「设置 → 刮削器安装」装一个社区包，或改用「URL」模式。`
- `pages/PerformerScrapePage.ets:471` — `读取 BOX 源失败：`
- `pages/PerformerScrapePage.ets:478` — `没有可用的 BOX 源：请重新加载识别源后再试。`
- `pages/PerformerScrapePage.ets:483` — `BOX 源未选中或已失效：请重新选择一个识别源。`
- `pages/PerformerScrapePage.ets:489` — `智能刮削中…`
- `pages/PerformerScrapePage.ets:489` — `刮削中…`
- `pages/PerformerScrapePage.ets:523` — `这个链接没刮到内容：确认是演员详情页而不是列表页，或换个站点`
- `pages/PerformerScrapePage.ets:524` — `没有匹配结果：换一个刮削器，或把演员网页链接贴到「URL」模式再刮`
- `pages/PerformerScrapePage.ets:595` — `智能刮削成功，确认后写回`
- `pages/PerformerScrapePage.ets:595` — `刮削成功，确认后写回`
- `pages/PerformerScrapePage.ets:610` — `缺少演员 ID，无法写回`
- `pages/PerformerScrapePage.ets:618` — `写回中…`
- `pages/PerformerScrapePage.ets:624` — `读取演员失败，无法写回`
- `pages/PerformerScrapePage.ets:727` — `　保留原有封面`
- `pages/PerformerScrapePage.ets:732` — `　已补封面`
- `pages/PerformerScrapePage.ets:736` — `　封面改用直链，由服务端下载`
- `pages/PerformerScrapePage.ets:773` — `写回失败（服务端未返回 id）`
- `pages/PerformerScrapePage.ets:779` — `名字未变`
- `pages/PerformerScrapePage.ets:779` — `，已添加`
- `pages/PerformerScrapePage.ets:779` — ` 个别名`
- `pages/PerformerScrapePage.ets:780` — `已写入名字`
- `pages/PerformerScrapePage.ets:781` — `写回成功`
- `pages/PerformerScrapePage.ets:782` — `　标签`
- `pages/PerformerScrapePage.ets:783` — `，已新建`
- `pages/PerformerScrapePage.ets:783` — ` 个`
- `pages/PerformerScrapePage.ets:784` — `　链接`
- `pages/PerformerScrapePage.ets:786` — `　保留原有资料`
- `pages/PerformerScrapePage.ets:786` — ` 项`
- `pages/PerformerScrapePage.ets:791` — `写回失败：`
- `pages/PerformerScrapePage.ets:886` — `从演员详情页进入可写回`
- `pages/PerformerScrapePage.ets:898` — `按名称`
- `pages/PerformerScrapePage.ets:899` — `按 URL`
- `pages/PerformerScrapePage.ets:910` — `识别源`
- `pages/PerformerScrapePage.ets:922` — `智能`
- `pages/PerformerScrapePage.ets:959` — `BOX 源刷新失败，显示的是上次的列表：`
- `pages/PerformerScrapePage.ets:977` — `读取 BOX 源失败：`
- `pages/PerformerScrapePage.ets:981` — `重试`
- `pages/PerformerScrapePage.ets:994` — `服务端没有配置 stash-box 源：先在 Stash 设置里添加`
- `pages/PerformerScrapePage.ets:1019` — `刮削器`
- `pages/PerformerScrapePage.ets:1035` — `安装`
- `pages/PerformerScrapePage.ets:1068` — `已选`
- `pages/PerformerScrapePage.ets:1092` — `输入演员网页 URL`
- `pages/PerformerScrapePage.ets:1104` — `服务端按链接自动判断站点，不用手选刮削器。`
- `pages/PerformerScrapePage.ets:1110` — `输入演员名称`
- `pages/PerformerScrapePage.ets:1124` — `智能模式：自动尝试所有 BOX 源，取第一个有结果的源。`
- `pages/PerformerScrapePage.ets:1125` — `用选中的 BOX 源按名字查这个演员。`
- `pages/PerformerScrapePage.ets:1126` — `默认填的是这个演员的名字，可以改成别名或英文名再搜。`
- `pages/PerformerScrapePage.ets:1149` — `刮削结果`
- `pages/PerformerScrapePage.ets:1154` — `来源：`
- `pages/PerformerScrapePage.ets:1174` — `(无名字)`
- `pages/PerformerScrapePage.ets:1182` — `别名`
- `pages/PerformerScrapePage.ets:1189` — `性别`
- `pages/PerformerScrapePage.ets:1190` — `生日`
- `pages/PerformerScrapePage.ets:1191` — `逝世`
- `pages/PerformerScrapePage.ets:1192` — `国家`
- `pages/PerformerScrapePage.ets:1193` — `种族`
- `pages/PerformerScrapePage.ets:1194` — `瞳色`
- `pages/PerformerScrapePage.ets:1195` — `发色`
- `pages/PerformerScrapePage.ets:1196` — `胸部`
- `pages/PerformerScrapePage.ets:1197` — `身高`
- `pages/PerformerScrapePage.ets:1198` — `体重`
- `pages/PerformerScrapePage.ets:1199` — `三围`
- `pages/PerformerScrapePage.ets:1200` — `出道`
- `pages/PerformerScrapePage.ets:1201` — `引退`
- `pages/PerformerScrapePage.ets:1205` — `标签`
- `pages/PerformerScrapePage.ets:1241` — `写回规则：名字不改，刮到的不同名字并入别名；其余只补空缺。`
- `pages/PerformerScrapePage.ets:1247` — `写回中…`
- `pages/PerformerScrapePage.ets:1247` — `写回该演员`
- `pages/PerformerScrapePage.ets:1273` — `处理中…`
- `pages/PerformerScrapePage.ets:1273` — `重新智能刮削`
- `pages/PerformerScrapePage.ets:1273` — `重新刮削`
- `pages/PerformerScrapePage.ets:1286` — `返回`
- `pages/PerformerScrapePage.ets:1301` — `处理中…`
- `pages/PerformerScrapePage.ets:1301` — `智能刮削`
- `pages/PerformerScrapePage.ets:1301` — `开始刮削`

### `pages/ScanPage.ets`（82 处）

- `pages/ScanPage.ets:56` — `全量重扫`
- `pages/ScanPage.ets:56` — `扫描媒体库`
- `pages/ScanPage.ets:58` — `会重新读取所有文件并重建元数据，耗时较长。确定继续？`
- `pages/ScanPage.ets:59` — `只扫描新增或变更的文件，速度较快。确定继续？`
- `pages/ScanPage.ets:60` — `取消`
- `pages/ScanPage.ets:62` — `开始`
- `pages/ScanPage.ets:75` — `全量重扫`
- `pages/ScanPage.ets:75` — `增量扫描`
- `pages/ScanPage.ets:75` — ` 已提交`
- `pages/ScanPage.ets:75` — `提交失败`
- `pages/ScanPage.ets:77` — `已提交，可在任务队列查看进度`
- `pages/ScanPage.ets:77` — `提交失败`
- `pages/ScanPage.ets:81` — `失败：`
- `pages/ScanPage.ets:82` — `扫描失败：`
- `pages/ScanPage.ets:95` — `读取库路径失败：`
- `pages/ScanPage.ets:141` — `请先选择文件夹`
- `pages/ScanPage.ets:146` — `选择性扫描`
- `pages/ScanPage.ets:147` — `将扫描`
- `pages/ScanPage.ets:147` — ` 个文件夹，其余目录不受影响。`
- `pages/ScanPage.ets:148` — `取消`
- `pages/ScanPage.ets:150` — `开始`
- `pages/ScanPage.ets:164` — `选择性扫描`
- `pages/ScanPage.ets:164` — ` 个目录 已提交`
- `pages/ScanPage.ets:164` — `提交失败`
- `pages/ScanPage.ets:165` — `已提交`
- `pages/ScanPage.ets:165` — `提交失败`
- `pages/ScanPage.ets:167` — `失败：`
- `pages/ScanPage.ets:168` — `扫描失败：`
- `pages/ScanPage.ets:191` — `\n范围：已选`
- `pages/ScanPage.ets:191` — ` 个文件夹`
- `pages/ScanPage.ets:191` — `\n范围：整个媒体库`
- `pages/ScanPage.ets:193` — `预演清理`
- `pages/ScanPage.ets:193` — `清理缺失文件`
- `pages/ScanPage.ets:195` — `只统计会被清理的条目，不会真的删除。`
- `pages/ScanPage.ets:196` — `会移除库中已不存在的文件记录，不会动磁盘上的文件。`
- `pages/ScanPage.ets:197` — `取消`
- `pages/ScanPage.ets:199` — `开始预演`
- `pages/ScanPage.ets:199` — `开始清理`
- `pages/ScanPage.ets:213` — `预演清理`
- `pages/ScanPage.ets:213` — `清理`
- `pages/ScanPage.ets:213` — ` 已提交`
- `pages/ScanPage.ets:213` — `提交失败`
- `pages/ScanPage.ets:214` — `已提交，结果见任务队列`
- `pages/ScanPage.ets:214` — `提交失败`
- `pages/ScanPage.ets:216` — `失败：`
- `pages/ScanPage.ets:217` — `清理失败：`
- `pages/ScanPage.ets:267` — `选择扫描文件夹（可多选）`
- `pages/ScanPage.ets:277` — `关闭`
- `pages/ScanPage.ets:283` — `搜索文件夹`
- `pages/ScanPage.ets:310` — `全选`
- `pages/ScanPage.ets:319` — `清空`
- `pages/ScanPage.ets:324` — `已选`
- `pages/ScanPage.ets:324` — ` 个`
- `pages/ScanPage.ets:336` — `读取中…`
- `pages/ScanPage.ets:373` — `提交中…`
- `pages/ScanPage.ets:373` — `扫描选中文件夹`
- `pages/ScanPage.ets:411` — `正在提交…`
- `pages/ScanPage.ets:411` — `媒体库扫描`
- `pages/ScanPage.ets:418` — `扫描媒体库`
- `pages/ScanPage.ets:419` — `只处理新增或变更的文件，速度较快`
- `pages/ScanPage.ets:424` — `全量重扫`
- `pages/ScanPage.ets:425` — `重新读取全部文件并重建元数据，耗时较长`
- `pages/ScanPage.ets:433` — `扫描指定文件夹`
- `pages/ScanPage.ets:437` — `未选择文件夹`
- `pages/ScanPage.ets:447` — `选择文件夹`
- `pages/ScanPage.ets:484` — `已选`
- `pages/ScanPage.ets:484` — ` 个`
- `pages/ScanPage.ets:494` — `重新选择`
- `pages/ScanPage.ets:503` — `提交中…`
- `pages/ScanPage.ets:503` — `扫描选中文件夹`
- `pages/ScanPage.ets:525` — `清理缺失文件`
- `pages/ScanPage.ets:527` — `移除库中已不存在的文件记录。磁盘上的文件不会被删除。`
- `pages/ScanPage.ets:534` — `只清理已选的`
- `pages/ScanPage.ets:534` — ` 个文件夹`
- `pages/ScanPage.ets:535` — `只清理已选文件夹（未选择则整库）`
- `pages/ScanPage.ets:558` — `提交中…`
- `pages/ScanPage.ets:558` — `预演`
- `pages/ScanPage.ets:575` — `提交中…`
- `pages/ScanPage.ets:575` — `清理`
- `pages/ScanPage.ets:607` — `查看任务队列进度`
- `pages/ScanPage.ets:622` — `上次操作：`
- `pages/ScanPage.ets:629` — `扫描在 Stash 服务端后台执行，提交后可以离开此页；进度请到「任务队列」查看。`

### `pages/ScrapePage.ets`（80 处）

- `pages/ScrapePage.ets:167` — `未命名`
- `pages/ScrapePage.ets:214` — `刮削器加载失败：`
- `pages/ScrapePage.ets:301` — `这个刮削器只能按 URL 刮，不支持按名称搜：复制作品网页链接，切到「URL」模式再试。`
- `pages/ScrapePage.ets:304` — `源站拒绝访问（403 反爬）。换一个刮削器试试；或让 Stash 走 FlareSolverr 再刮。`
- `pages/ScrapePage.ets:307` — `请求被网关 / 代理拒绝（400）。检查 Stash 容器的代理是否可用后再试。`
- `pages/ScrapePage.ets:309` — `超时`
- `pages/ScrapePage.ets:310` — `刮削超时：站点响应太慢，换一个刮削器或稍后重试。`
- `pages/ScrapePage.ets:312` — `网络错误`
- `pages/ScrapePage.ets:316` — `刮削器返回了空结果，换一个刮削器试试。`
- `pages/ScrapePage.ets:318` — `刮削失败：`
- `pages/ScrapePage.ets:341` — `读取短片失败`
- `pages/ScrapePage.ets:350` — `已读取标题`
- `pages/ScrapePage.ets:356` — `该短片没有文件路径`
- `pages/ScrapePage.ets:374` — `读取文件名失败：`
- `pages/ScrapePage.ets:381` — `没有可用的刮削器：先去「刮削器安装」装一个，或检查服务端`
- `pages/ScrapePage.ets:382` — `当前模式没有可用刮削器：切到「URL」模式再试，或去装一个支持该模式的刮削器。`
- `pages/ScrapePage.ets:390` — `请输入标题（未关联短片时需手填）`
- `pages/ScrapePage.ets:391` — `请输入名称`
- `pages/ScrapePage.ets:391` — `请输入 URL`
- `pages/ScrapePage.ets:397` — `「短片标题」模式需要先关联一条短片：从短片详情页进刮削，或改用「名称」/「URL」模式。`
- `pages/ScrapePage.ets:403` — `刮削中…`
- `pages/ScrapePage.ets:419` — `这个链接没刮到内容：确认链接是作品页而不是列表页，或换个站点`
- `pages/ScrapePage.ets:420` — `没有匹配结果：换一个刮削器，或把作品链接贴到「URL」模式再刮`
- `pages/ScrapePage.ets:473` — `刮削成功`
- `pages/ScrapePage.ets:488` — `缺少短片 ID，无法写回`
- `pages/ScrapePage.ets:492` — `写回中…`
- `pages/ScrapePage.ets:569` — `　封面已写入`
- `pages/ScrapePage.ets:572` — `　封面改用直链，由服务端下载`
- `pages/ScrapePage.ets:577` — `标题`
- `pages/ScrapePage.ets:580` — `简介`
- `pages/ScrapePage.ets:583` — `日期`
- `pages/ScrapePage.ets:586` — `番号`
- `pages/ScrapePage.ets:589` — `导演`
- `pages/ScrapePage.ets:597` — `基础字段写回失败（服务端未返回 id）`
- `pages/ScrapePage.ets:605` — `基础字段写回失败：`
- `pages/ScrapePage.ets:624` — `解析关联（`
- `pages/ScrapePage.ets:624` — ` 个标签）…`
- `pages/ScrapePage.ets:653` — `名字转 ID 失败：`
- `pages/ScrapePage.ets:673` — `　写入工作室`
- `pages/ScrapePage.ets:675` — `　保留原有工作室`
- `pages/ScrapePage.ets:677` — `写回成功`
- `pages/ScrapePage.ets:677` — `关联字段写回失败（服务端未返回 id）`
- `pages/ScrapePage.ets:678` — `标题未变　演员`
- `pages/ScrapePage.ets:679` — ` · 标签`
- `pages/ScrapePage.ets:680` — `标题已更新　演员`
- `pages/ScrapePage.ets:681` — ` · 标签`
- `pages/ScrapePage.ets:682` — `　保留原有：`
- `pages/ScrapePage.ets:689` — `关联字段写回失败：`
- `pages/ScrapePage.ets:727` — `写回目标已就绪`
- `pages/ScrapePage.ets:727` — `从详情页进入可写回`
- `pages/ScrapePage.ets:739` — `短片标题`
- `pages/ScrapePage.ets:740` — `名称`
- `pages/ScrapePage.ets:758` — `刮削器`
- `pages/ScrapePage.ets:774` — `安装`
- `pages/ScrapePage.ets:807` — `已选`
- `pages/ScrapePage.ets:831` — `可刮站点：点标签自动填入链接前缀，再补上作品 ID`
- `pages/ScrapePage.ets:850` — `已填入前缀，补上作品 ID 后点「开始刮削」`
- `pages/ScrapePage.ets:878` — `读取短片标题`
- `pages/ScrapePage.ets:891` — `已关联短片，自动读取标题`
- `pages/ScrapePage.ets:891` — `未关联短片，可手动输入`
- `pages/ScrapePage.ets:902` — `重新读取标题`
- `pages/ScrapePage.ets:911` — `输入片名进行刮削`
- `pages/ScrapePage.ets:924` — `输入网页 URL`
- `pages/ScrapePage.ets:954` — `切到「URL」模式`
- `pages/ScrapePage.ets:969` — `刮削结果`
- `pages/ScrapePage.ets:984` — `刮削器未提供封面`
- `pages/ScrapePage.ets:997` — `(无标题)`
- `pages/ScrapePage.ets:1004` — `日期`
- `pages/ScrapePage.ets:1005` — `   番号`
- `pages/ScrapePage.ets:1006` — `   导演`
- `pages/ScrapePage.ets:1014` — `工作室`
- `pages/ScrapePage.ets:1038` — `标签`
- `pages/ScrapePage.ets:1065` — `演员`
- `pages/ScrapePage.ets:1106` — `写回中…`
- `pages/ScrapePage.ets:1106` — `写回该短片`
- `pages/ScrapePage.ets:1132` — `处理中…`
- `pages/ScrapePage.ets:1132` — `重新刮削`
- `pages/ScrapePage.ets:1145` — `返回`
- `pages/ScrapePage.ets:1160` — `处理中…`
- `pages/ScrapePage.ets:1160` — `开始刮削`

### `pages/TagDetailPage.ets`（78 处）

- `pages/TagDetailPage.ets:131` — `加载失败：`
- `pages/TagDetailPage.ets:173` — `刷新失败：`
- `pages/TagDetailPage.ets:273` — `名称不能为空`
- `pages/TagDetailPage.ets:292` — `已保存`
- `pages/TagDetailPage.ets:297` — `保存失败：`
- `pages/TagDetailPage.ets:363` — `加载候选失败：`
- `pages/TagDetailPage.ets:429` — `加载标签列表失败：`
- `pages/TagDetailPage.ets:445` — `已选保留：`
- `pages/TagDetailPage.ets:445` — `，再选要并入的标签`
- `pages/TagDetailPage.ets:451` — `不能把「保留的标签」自己并进去`
- `pages/TagDetailPage.ets:480` — `请先选择要保留的标签`
- `pages/TagDetailPage.ets:484` — `请至少选择 1 个要并入的标签`
- `pages/TagDetailPage.ets:495` — `请先选择要保留的标签，并至少选 1 个要并入的标签`
- `pages/TagDetailPage.ets:504` — `已合并`
- `pages/TagDetailPage.ets:510` — `合并失败：`
- `pages/TagDetailPage.ets:553` — `标签`
- `pages/TagDetailPage.ets:556` — ` 部短片`
- `pages/TagDetailPage.ets:564` — `简介`
- `pages/TagDetailPage.ets:565` — `别名`
- `pages/TagDetailPage.ets:567` — `父标签`
- `pages/TagDetailPage.ets:593` — `子标签`
- `pages/TagDetailPage.ets:624` — `编辑标签`
- `pages/TagDetailPage.ets:626` — `保存中…`
- `pages/TagDetailPage.ets:631` — `名称 *`
- `pages/TagDetailPage.ets:632` — `标签名称`
- `pages/TagDetailPage.ets:641` — `排序名（sort_name）`
- `pages/TagDetailPage.ets:642` — `如：AAA 前缀`
- `pages/TagDetailPage.ets:651` — `留空保存会清空该字段`
- `pages/TagDetailPage.ets:655` — `简介`
- `pages/TagDetailPage.ets:656` — `简介 / 备注`
- `pages/TagDetailPage.ets:665` — `别名（换行分隔，每行一个）`
- `pages/TagDetailPage.ets:666` — `每行一个别名`
- `pages/TagDetailPage.ets:676` — `收藏`
- `pages/TagDetailPage.ets:686` — `父标签 (`
- `pages/TagDetailPage.ets:718` — `收起候选`
- `pages/TagDetailPage.ets:718` — `选择父标签`
- `pages/TagDetailPage.ets:742` — `取消`
- `pages/TagDetailPage.ets:757` — `保存中…`
- `pages/TagDetailPage.ets:757` — `保存`
- `pages/TagDetailPage.ets:778` — `选择父标签（可多选，`
- `pages/TagDetailPage.ets:778` — ` 已选）`
- `pages/TagDetailPage.ets:788` — `关闭`
- `pages/TagDetailPage.ets:795` — `搜索标签名`
- `pages/TagDetailPage.ets:812` — `搜索`
- `pages/TagDetailPage.ets:824` — `加载中…`
- `pages/TagDetailPage.ets:828` — `没有可选标签`
- `pages/TagDetailPage.ets:861` — `合并标签`
- `pages/TagDetailPage.ets:870` — `取消`
- `pages/TagDetailPage.ets:877` — `第 1 步 / 3：选择要「保留」的标签（合并后的记录挂在它下面）`
- `pages/TagDetailPage.ets:879` — `第 2 步 / 3：勾选要「并入」的标签（可多选），它们会被删除`
- `pages/TagDetailPage.ets:880` — `第 3 步 / 3：确认合并`
- `pages/TagDetailPage.ets:886` — `搜索标签名`
- `pages/TagDetailPage.ets:903` — `搜索`
- `pages/TagDetailPage.ets:915` — `加载中…`
- `pages/TagDetailPage.ets:920` — `没有可选标签`
- `pages/TagDetailPage.ets:923` — `没有其他可选的标签`
- `pages/TagDetailPage.ets:941` — `保留它`
- `pages/TagDetailPage.ets:958` — `保留：`
- `pages/TagDetailPage.ets:967` — `重选`
- `pages/TagDetailPage.ets:973` — `已选并入`
- `pages/TagDetailPage.ets:973` — ` 个`
- `pages/TagDetailPage.ets:1018` — `上一步`
- `pages/TagDetailPage.ets:1033` — `下一步`
- `pages/TagDetailPage.ets:1048` — `确认合并`
- `pages/TagDetailPage.ets:1051` — `保留：`
- `pages/TagDetailPage.ets:1055` — `并入（`
- `pages/TagDetailPage.ets:1055` — ` 个）：`
- `pages/TagDetailPage.ets:1059` — `并入的标签会被删除，其短片关联会转到保留的标签。此操作不可撤销。`
- `pages/TagDetailPage.ets:1076` — `返回修改`
- `pages/TagDetailPage.ets:1091` — `合并中…`
- `pages/TagDetailPage.ets:1091` — `确认合并`
- `pages/TagDetailPage.ets:1119` — `（无标题）`
- `pages/TagDetailPage.ets:1136` — ` 部短片`
- `pages/TagDetailPage.ets:1150` — `编辑中`
- `pages/TagDetailPage.ets:1150` — `编辑`
- `pages/TagDetailPage.ets:1159` — `合并中`
- `pages/TagDetailPage.ets:1159` — `合并`
- `pages/TagDetailPage.ets:1184` — `短片`

### `pages/StudioDetailPage.ets`（74 处）

- `pages/StudioDetailPage.ets:85` — `缺少工作室参数，已返回`
- `pages/StudioDetailPage.ets:126` — `加载失败：`
- `pages/StudioDetailPage.ets:173` — `刷新失败：`
- `pages/StudioDetailPage.ets:190` — `作品 (`
- `pages/StudioDetailPage.ets:190` — `) · 搜索「`
- `pages/StudioDetailPage.ets:192` — `作品 (`
- `pages/StudioDetailPage.ets:223` — `搜索作品名`
- `pages/StudioDetailPage.ets:303` — `没有可用的浏览器：`
- `pages/StudioDetailPage.ets:306` — `打开链接失败：`
- `pages/StudioDetailPage.ets:368` — `工作室名称不能为空`
- `pages/StudioDetailPage.ets:386` — `已保存`
- `pages/StudioDetailPage.ets:391` — `保存失败：`
- `pages/StudioDetailPage.ets:423` — `加载失败：`
- `pages/StudioDetailPage.ets:491` — `选择父工作室（`
- `pages/StudioDetailPage.ets:501` — `关闭`
- `pages/StudioDetailPage.ets:508` — `搜索工作室名`
- `pages/StudioDetailPage.ets:525` — `搜索`
- `pages/StudioDetailPage.ets:537` — `加载中…`
- `pages/StudioDetailPage.ets:550` — `选择`
- `pages/StudioDetailPage.ets:570` — `编辑工作室`
- `pages/StudioDetailPage.ets:572` — `保存中…`
- `pages/StudioDetailPage.ets:577` — `名称 *`
- `pages/StudioDetailPage.ets:578` — `工作室名称`
- `pages/StudioDetailPage.ets:587` — `别名（每行一个）`
- `pages/StudioDetailPage.ets:588` — `每行一个别名`
- `pages/StudioDetailPage.ets:597` — `URL（每行一个）`
- `pages/StudioDetailPage.ets:607` — `详情`
- `pages/StudioDetailPage.ets:608` — `简介 / 备注`
- `pages/StudioDetailPage.ets:617` — `评分（0–100，0 = 未评分）`
- `pages/StudioDetailPage.ets:636` — `清空`
- `pages/StudioDetailPage.ets:647` — `星级`
- `pages/StudioDetailPage.ets:667` — `收藏`
- `pages/StudioDetailPage.ets:673` — `已整理`
- `pages/StudioDetailPage.ets:684` — `父工作室`
- `pages/StudioDetailPage.ets:711` — `更换`
- `pages/StudioDetailPage.ets:711` — `选择父工作室`
- `pages/StudioDetailPage.ets:724` — `清除父工作室`
- `pages/StudioDetailPage.ets:748` — `取消`
- `pages/StudioDetailPage.ets:763` — `保存中…`
- `pages/StudioDetailPage.ets:763` — `保存`
- `pages/StudioDetailPage.ets:798` — `（无名）`
- `pages/StudioDetailPage.ets:806` — ` 部作品`
- `pages/StudioDetailPage.ets:821` — `统计`
- `pages/StudioDetailPage.ets:825` — `别名`
- `pages/StudioDetailPage.ets:826` — `已整理`
- `pages/StudioDetailPage.ets:826` — `是`
- `pages/StudioDetailPage.ets:826` — `否`
- `pages/StudioDetailPage.ets:827` — `评分`
- `pages/StudioDetailPage.ets:829` — `短片`
- `pages/StudioDetailPage.ets:829` — ` 部`
- `pages/StudioDetailPage.ets:830` — `图片`
- `pages/StudioDetailPage.ets:830` — ` 张`
- `pages/StudioDetailPage.ets:831` — `画廊`
- `pages/StudioDetailPage.ets:831` — ` 个`
- `pages/StudioDetailPage.ets:832` — `演员`
- `pages/StudioDetailPage.ets:832` — ` 位`
- `pages/StudioDetailPage.ets:833` — `集合`
- `pages/StudioDetailPage.ets:833` — ` 个`
- `pages/StudioDetailPage.ets:834` — `射精`
- `pages/StudioDetailPage.ets:834` — ` 次`
- `pages/StudioDetailPage.ets:851` — `层级`
- `pages/StudioDetailPage.ets:855` — `父工作室`
- `pages/StudioDetailPage.ets:856` — `子工作室`
- `pages/StudioDetailPage.ets:868` — `链接 (`
- `pages/StudioDetailPage.ets:873` — `没有链接`
- `pages/StudioDetailPage.ets:898` — `标签 (`
- `pages/StudioDetailPage.ets:930` — `（无标题）`
- `pages/StudioDetailPage.ets:947` — ` 部作品`
- `pages/StudioDetailPage.ets:979` — `编辑中`
- `pages/StudioDetailPage.ets:979` — `编辑`
- `pages/StudioDetailPage.ets:987` — `刷新`
- `pages/StudioDetailPage.ets:1013` — `没有匹配「`
- `pages/StudioDetailPage.ets:1013` — `」的作品`
- `pages/StudioDetailPage.ets:1030` — `加载中…`

### `pages/GroupDetailPage.ets`（62 处）

- `pages/GroupDetailPage.ets:103` — `没有可用的浏览器：`
- `pages/GroupDetailPage.ets:106` — `打开链接失败：`
- `pages/GroupDetailPage.ets:123` — `加载失败：`
- `pages/GroupDetailPage.ets:166` — `刷新失败：`
- `pages/GroupDetailPage.ets:191` — `集合`
- `pages/GroupDetailPage.ets:238` — `未评分`
- `pages/GroupDetailPage.ets:238` — ` 星（`
- `pages/GroupDetailPage.ets:283` — `导演`
- `pages/GroupDetailPage.ets:387` — `名称不能为空`
- `pages/GroupDetailPage.ets:393` — `时长请填数字（单位：秒）`
- `pages/GroupDetailPage.ets:398` — `评分请填 0–100 的数字`
- `pages/GroupDetailPage.ets:434` — `已保存`
- `pages/GroupDetailPage.ets:438` — `保存失败：`
- `pages/GroupDetailPage.ets:447` — `删除集合`
- `pages/GroupDetailPage.ets:448` — `将删除「`
- `pages/GroupDetailPage.ets:448` — `」。集合里的短片不会被删除，只是解除关联。确定继续？`
- `pages/GroupDetailPage.ets:450` — `取消`
- `pages/GroupDetailPage.ets:455` — `删除`
- `pages/GroupDetailPage.ets:471` — `已删除集合`
- `pages/GroupDetailPage.ets:475` — `删除失败：`
- `pages/GroupDetailPage.ets:507` — `加载失败：`
- `pages/GroupDetailPage.ets:597` — ` 部短片`
- `pages/GroupDetailPage.ets:604` — `时长`
- `pages/GroupDetailPage.ets:613` — `评分`
- `pages/GroupDetailPage.ets:625` — `工作室`
- `pages/GroupDetailPage.ets:649` — `标签`
- `pages/GroupDetailPage.ets:679` — `别名`
- `pages/GroupDetailPage.ets:697` — `链接`
- `pages/GroupDetailPage.ets:719` — `编辑`
- `pages/GroupDetailPage.ets:723` — `删除`
- `pages/GroupDetailPage.ets:738` — `编辑集合`
- `pages/GroupDetailPage.ets:741` — `名称`
- `pages/GroupDetailPage.ets:742` — `名称`
- `pages/GroupDetailPage.ets:751` — `别名（单个字符串，用逗号分隔）`
- `pages/GroupDetailPage.ets:752` — `如 别名A, 别名B`
- `pages/GroupDetailPage.ets:763` — `日期`
- `pages/GroupDetailPage.ets:776` — `时长（秒）`
- `pages/GroupDetailPage.ets:777` — `如 5400`
- `pages/GroupDetailPage.ets:793` — `评分（0–100）`
- `pages/GroupDetailPage.ets:807` — `导演`
- `pages/GroupDetailPage.ets:808` — `导演`
- `pages/GroupDetailPage.ets:821` — `简介`
- `pages/GroupDetailPage.ets:822` — `简介 / 剧情概要`
- `pages/GroupDetailPage.ets:832` — `工作室`
- `pages/GroupDetailPage.ets:860` — `选择`
- `pages/GroupDetailPage.ets:870` — `标签 (`
- `pages/GroupDetailPage.ets:897` — `选择`
- `pages/GroupDetailPage.ets:907` — `URL（每行一个）`
- `pages/GroupDetailPage.ets:930` — `取消`
- `pages/GroupDetailPage.ets:945` — `保存中…`
- `pages/GroupDetailPage.ets:945` — `保存`
- `pages/GroupDetailPage.ets:965` — `选择工作室`
- `pages/GroupDetailPage.ets:965` — `选择标签`
- `pages/GroupDetailPage.ets:976` — `关闭`
- `pages/GroupDetailPage.ets:983` — `搜索名称`
- `pages/GroupDetailPage.ets:1000` — `搜索`
- `pages/GroupDetailPage.ets:1012` — `加载中…`
- `pages/GroupDetailPage.ets:1032` — `选择`
- `pages/GroupDetailPage.ets:1060` — `（无标题）`
- `pages/GroupDetailPage.ets:1077` — ` 部短片`
- `pages/GroupDetailPage.ets:1093` — `短片`
- `pages/GroupDetailPage.ets:1103` — `这个集合还没有短片`

### `pages/DedupePage.ets`（59 处）

- `pages/DedupePage.ets:69` — `正在扫描…`
- `pages/DedupePage.ets:84` — `没有找到重复项（调大指纹距离再试）`
- `pages/DedupePage.ets:85` — `找到`
- `pages/DedupePage.ets:85` — ` 组重复`
- `pages/DedupePage.ets:87` — `扫描失败：`
- `pages/DedupePage.ets:165` — `（无标题）`
- `pages/DedupePage.ets:225` — `时长相同`
- `pages/DedupePage.ets:226` — `时长`
- `pages/DedupePage.ets:231` — `大小`
- `pages/DedupePage.ets:236` — `分辨率不同`
- `pages/DedupePage.ets:238` — `与所选一致`
- `pages/DedupePage.ets:244` — `当前保留`
- `pages/DedupePage.ets:248` — `与所选一致`
- `pages/DedupePage.ets:274` — `删除文件`
- `pages/DedupePage.ets:300` — `已删除`
- `pages/DedupePage.ets:300` — ` 条重复项`
- `pages/DedupePage.ets:301` — `（含磁盘文件）`
- `pages/DedupePage.ets:301` — `（文件保留）`
- `pages/DedupePage.ets:303` — `删除失败：`
- `pages/DedupePage.ets:324` — `已合并`
- `pages/DedupePage.ets:324` — ` 条到所选保留项`
- `pages/DedupePage.ets:326` — `合并失败：`
- `pages/DedupePage.ets:335` — `指纹距离`
- `pages/DedupePage.ets:337` — `完全一致`
- `pages/DedupePage.ets:358` — `0 = 完全一致；调大后会多出相似但不完全相同的条目`
- `pages/DedupePage.ets:363` — `时长差`
- `pages/DedupePage.ets:365` — `不限`
- `pages/DedupePage.ets:365` — ` 秒`
- `pages/DedupePage.ets:386` — `0 = 不限；组内时长跨度超过阈值就整组隐藏（本地过滤，拖动即时生效）`
- `pages/DedupePage.ets:399` — `处理中…`
- `pages/DedupePage.ets:399` — `开始扫描`
- `pages/DedupePage.ets:435` — `保留`
- `pages/DedupePage.ets:478` — `第`
- `pages/DedupePage.ets:478` — ` 组`
- `pages/DedupePage.ets:481` — ` 条`
- `pages/DedupePage.ets:498` — `保留：`
- `pages/DedupePage.ets:511` — `合并到所选`
- `pages/DedupePage.ets:526` — `删除其余`
- `pages/DedupePage.ets:544` — `删除重复项`
- `pages/DedupePage.ets:554` — `同时删除磁盘文件`
- `pages/DedupePage.ets:555` — `默认只删库内记录，文件留在磁盘上`
- `pages/DedupePage.ets:570` — `文件将被永久删除，无法恢复。请输入「删除文件」确认：`
- `pages/DedupePage.ets:574` — `删除文件`
- `pages/DedupePage.ets:588` — `取消`
- `pages/DedupePage.ets:598` — `删除（含文件）`
- `pages/DedupePage.ets:598` — `删除`
- `pages/DedupePage.ets:628` — `保留《`
- `pages/DedupePage.ets:628` — `》，删除其余`
- `pages/DedupePage.ets:628` — ` 条`
- `pages/DedupePage.ets:645` — `共`
- `pages/DedupePage.ets:645` — ` 组 · 显示`
- `pages/DedupePage.ets:646` — ` 组`
- `pages/DedupePage.ets:647` — `（时长差隐藏`
- `pages/DedupePage.ets:647` — ` 组）`
- `pages/DedupePage.ets:648` — `　点封面选保留，长按看详情`
- `pages/DedupePage.ets:655` — `正在扫描…`
- `pages/DedupePage.ets:657` — `当前时长差下没有可显示的组，调大阈值试试`
- `pages/DedupePage.ets:657` — `没有找到重复项`
- `pages/DedupePage.ets:658` — `调好距离后点「开始扫描」`

### `pages/IdentifyPage.ets`（57 处）

- `pages/IdentifyPage.ets:272` — `刮削器 ·`
- `pages/IdentifyPage.ets:394` — `请至少选择一个识别来源`
- `pages/IdentifyPage.ets:398` — `请选择至少一个文件夹，或改为识别全部`
- `pages/IdentifyPage.ets:410` — `已在服务端开始识别，任务 ID：`
- `pages/IdentifyPage.ets:411` — `已在服务端开始识别`
- `pages/IdentifyPage.ets:412` — `已在服务端开始识别`
- `pages/IdentifyPage.ets:415` — `识别失败：`
- `pages/IdentifyPage.ets:416` — `识别失败：`
- `pages/IdentifyPage.ets:495` — `识别范围`
- `pages/IdentifyPage.ets:496` — `按文件名自动匹配元数据；选择文件夹则只识别该目录内的短片。`
- `pages/IdentifyPage.ets:513` — `全部短片`
- `pages/IdentifyPage.ets:517` — `识别媒体库里的所有短片`
- `pages/IdentifyPage.ets:550` — `指定库文件夹`
- `pages/IdentifyPage.ets:555` — `已选`
- `pages/IdentifyPage.ets:555` — ` 个文件夹`
- `pages/IdentifyPage.ets:556` — `只识别选中的目录`
- `pages/IdentifyPage.ets:573` — `还没有选择文件夹`
- `pages/IdentifyPage.ets:608` — `选择文件夹`
- `pages/IdentifyPage.ets:636` — `识别来源`
- `pages/IdentifyPage.ets:637` — `按勾选顺序匹配，第一个命中即采用（可多选）。`
- `pages/IdentifyPage.ets:642` — `已选`
- `pages/IdentifyPage.ets:642` — ` 个来源`
- `pages/IdentifyPage.ets:653` — `全选`
- `pages/IdentifyPage.ets:665` — `清空`
- `pages/IdentifyPage.ets:674` — `服务器未配置任何刮削器或 Stash-box，请先在 Stash 网页端配置。`
- `pages/IdentifyPage.ets:681` — `刮削器`
- `pages/IdentifyPage.ets:723` — `匹配顺序：`
- `pages/IdentifyPage.ets:748` — `识别选项`
- `pages/IdentifyPage.ets:749` — `匹配成功后的默认写入行为。`
- `pages/IdentifyPage.ets:754` — `自动设置封面`
- `pages/IdentifyPage.ets:755` — `识别成功后用匹配结果设置封面图`
- `pages/IdentifyPage.ets:764` — `标记为已整理`
- `pages/IdentifyPage.ets:765` — `识别成功后把短片标记为已整理（organized）`
- `pages/IdentifyPage.ets:774` — `跳过多个匹配`
- `pages/IdentifyPage.ets:775` — `多个结果同时匹配时跳过，避免写错元数据`
- `pages/IdentifyPage.ets:784` — `跳过单名演员`
- `pages/IdentifyPage.ets:785` — `演员只有一个名字时跳过，减少误匹配`
- `pages/IdentifyPage.ets:793` — `提交中…`
- `pages/IdentifyPage.ets:793` — `开始批量识别`
- `pages/IdentifyPage.ets:807` — `识别在 Stash 后台任务中运行，提交后可在「任务队列」查看进度。`
- `pages/IdentifyPage.ets:841` — `查看任务队列`
- `pages/IdentifyPage.ets:870` — `正在读取服务器配置…`
- `pages/IdentifyPage.ets:885` — `读取失败`
- `pages/IdentifyPage.ets:891` — `重试`
- `pages/IdentifyPage.ets:916` — `选择识别文件夹（可多选）`
- `pages/IdentifyPage.ets:927` — `关闭`
- `pages/IdentifyPage.ets:934` — `搜索文件夹`
- `pages/IdentifyPage.ets:954` — `全选`
- `pages/IdentifyPage.ets:964` — `清空`
- `pages/IdentifyPage.ets:970` — `已选`
- `pages/IdentifyPage.ets:970` — ` 个`
- `pages/IdentifyPage.ets:1013` — `确定（`
- `pages/IdentifyPage.ets:1013` — ` 个）`
- `pages/IdentifyPage.ets:1049` — `批量识别`
- `pages/IdentifyPage.ets:1050` — `按来源顺序自动匹配短片元数据`
- `pages/IdentifyPage.ets:1068` — `刷新失败：`
- `pages/IdentifyPage.ets:1080` — `重试`

### `pages/FantiaPage.ets`（55 处）

- `pages/FantiaPage.ets:112` — `请填 Fantia 作品 ID（纯数字），也可以直接粘贴作品链接`
- `pages/FantiaPage.ets:119` — `刮削中…`
- `pages/FantiaPage.ets:125` — `这个 ID 没刮到内容：确认是作品页而不是列表页，或确认 ID 属于「`
- `pages/FantiaPage.ets:126` — `投稿 posts`
- `pages/FantiaPage.ets:126` — `商品 products`
- `pages/FantiaPage.ets:167` — `刮削成功`
- `pages/FantiaPage.ets:186` — `先填作品 ID，再下拉刷新`
- `pages/FantiaPage.ets:198` — `作品不存在（404）：ID 或类型选错了，检查后再试。`
- `pages/FantiaPage.ets:201` — `Fantia 拒绝了请求（403 反爬）：检查 Stash 侧的 Cookie / CookieCloud 是否还有效。`
- `pages/FantiaPage.ets:204` — `请求被网关 / 代理拒绝（400）：先确认 Stash 容器能正常访问 fantia.jp。`
- `pages/FantiaPage.ets:206` — `超时`
- `pages/FantiaPage.ets:207` — `刮削超时：Fantia 响应慢，稍后重试。`
- `pages/FantiaPage.ets:209` — `刮削失败：`
- `pages/FantiaPage.ets:216` — `没有关联短片：从短片详情页进入才能写回`
- `pages/FantiaPage.ets:220` — `写回中…`
- `pages/FantiaPage.ets:292` — `　封面已写入`
- `pages/FantiaPage.ets:295` — `　封面改用直链，由服务端下载`
- `pages/FantiaPage.ets:303` — `基础字段写回失败（服务端未返回 id）`
- `pages/FantiaPage.ets:309` — `基础字段写回失败：`
- `pages/FantiaPage.ets:348` — `名字转 ID 失败：`
- `pages/FantiaPage.ets:365` — `写回成功`
- `pages/FantiaPage.ets:365` — `关联字段写回失败（服务端未返回 id）`
- `pages/FantiaPage.ets:366` — `标题未变`
- `pages/FantiaPage.ets:366` — `标题已更新`
- `pages/FantiaPage.ets:369` — `　写入工作室`
- `pages/FantiaPage.ets:371` — `　保留原有工作室`
- `pages/FantiaPage.ets:374` — `　演员`
- `pages/FantiaPage.ets:375` — ` · 标签`
- `pages/FantiaPage.ets:378` — `关联字段写回失败：`
- `pages/FantiaPage.ets:421` — `Fantia 刮削`
- `pages/FantiaPage.ets:422` — `写回目标已就绪`
- `pages/FantiaPage.ets:422` — `从短片详情进入可写回`
- `pages/FantiaPage.ets:427` — `下拉刷新刮削结果`
- `pages/FantiaPage.ets:431` — `投稿 posts`
- `pages/FantiaPage.ets:432` — `商品 products`
- `pages/FantiaPage.ets:440` — `作品 ID`
- `pages/FantiaPage.ets:444` — `只要数字，例如 123456`
- `pages/FantiaPage.ets:459` — `将按`
- `pages/FantiaPage.ets:459` — ` 刮削`
- `pages/FantiaPage.ets:460` — `也可以直接粘贴作品链接，会自动取末尾的数字 ID`
- `pages/FantiaPage.ets:484` — `刮削结果`
- `pages/FantiaPage.ets:494` — `(无标题)`
- `pages/FantiaPage.ets:500` — `日期`
- `pages/FantiaPage.ets:501` — `   番号`
- `pages/FantiaPage.ets:508` — `工作室`
- `pages/FantiaPage.ets:512` — `（有则保留 · 无则写入）`
- `pages/FantiaPage.ets:524` — `演员`
- `pages/FantiaPage.ets:539` — `标签`
- `pages/FantiaPage.ets:566` — `写回中…`
- `pages/FantiaPage.ets:566` — `写回该短片`
- `pages/FantiaPage.ets:602` — `处理中…`
- `pages/FantiaPage.ets:602` — `重新刮削`
- `pages/FantiaPage.ets:615` — `返回`
- `pages/FantiaPage.ets:630` — `处理中…`
- `pages/FantiaPage.ets:630` — `开始刮削`

### `pages/SettingsPage.ets`（55 处）

- `pages/SettingsPage.ets:58` — `检测中…`
- `pages/SettingsPage.ets:141` — `测速中…`
- `pages/SettingsPage.ets:144` — `不可达`
- `pages/SettingsPage.ets:162` — `已切换到「`
- `pages/SettingsPage.ets:166` — `切换失败：`
- `pages/SettingsPage.ets:180` — `请输入档案名称`
- `pages/SettingsPage.ets:185` — `改名失败：名称已存在`
- `pages/SettingsPage.ets:191` — `已改名为「`
- `pages/SettingsPage.ets:196` — `删除档案`
- `pages/SettingsPage.ets:197` — `删除档案「`
- `pages/SettingsPage.ets:197` — `」？只删除本机保存的地址与 ApiKey，不影响服务器数据。`
- `pages/SettingsPage.ets:198` — `取消`
- `pages/SettingsPage.ets:200` — `删除`
- `pages/SettingsPage.ets:217` — `已删除「`
- `pages/SettingsPage.ets:223` — `当前档案没有配置内网地址`
- `pages/SettingsPage.ets:227` — `当前档案没有配置外网地址`
- `pages/SettingsPage.ets:236` — `已恢复自动选择`
- `pages/SettingsPage.ets:236` — `已锁定内网`
- `pages/SettingsPage.ets:236` — `已锁定外网`
- `pages/SettingsPage.ets:244` — `检测中…`
- `pages/SettingsPage.ets:249` — `已就绪`
- `pages/SettingsPage.ets:249` — `未创建`
- `pages/SettingsPage.ets:252` — `检测失败`
- `pages/SettingsPage.ets:267` — `已就绪`
- `pages/SettingsPage.ets:269` — `已创建收藏标签「FAVORITE」`
- `pages/SettingsPage.ets:269` — `收藏标签已存在`
- `pages/SettingsPage.ets:273` — `创建失败：`
- `pages/SettingsPage.ets:274` — `未创建`
- `pages/SettingsPage.ets:343` — `全量重扫`
- `pages/SettingsPage.ets:343` — `扫描媒体库`
- `pages/SettingsPage.ets:345` — `重新读取所有文件并重建元数据，耗时较长。确定继续？`
- `pages/SettingsPage.ets:346` — `只扫描新增或变更的文件，速度较快。确定继续？`
- `pages/SettingsPage.ets:347` — `取消`
- `pages/SettingsPage.ets:349` — `开始`
- `pages/SettingsPage.ets:362` — `扫描已提交，可在「任务队列」查看进度`
- `pages/SettingsPage.ets:362` — `扫描提交失败`
- `pages/SettingsPage.ets:365` — `扫描失败：`
- `pages/SettingsPage.ets:404` — `打开 GitHub 失败，请检查浏览器是否可用`
- `pages/SettingsPage.ets:592` — `当前地址：`
- `pages/SettingsPage.ets:592` — `内网`
- `pages/SettingsPage.ets:592` — `外网`
- `pages/SettingsPage.ets:593` — `未配置`
- `pages/SettingsPage.ets:628` — `收藏 = FAVORITE 标签 + favorite_at；新库首次收藏会自动创建`
- `pages/SettingsPage.ets:636` — `检测中…`
- `pages/SettingsPage.ets:680` — `档案名称`
- `pages/SettingsPage.ets:711` — `当前`
- `pages/SettingsPage.ets:720` — `内网`
- `pages/SettingsPage.ets:720` — `未配置`
- `pages/SettingsPage.ets:725` — `外网`
- `pages/SettingsPage.ets:725` — `未配置`
- `pages/SettingsPage.ets:763` — `正在测速…`
- `pages/SettingsPage.ets:764` — `延迟为 /graphql 实测（3 秒超时）；点击档案切换并回到首页`
- `pages/SettingsPage.ets:847` — `Stash 媒体库的鸿蒙原生客户端`
- `pages/SettingsPage.ets:852` — `读取中…`
- `pages/SettingsPage.ets:868` — `查看项目与下载更新`

### `pages/TagsPage.ets`（48 处）

- `pages/TagsPage.ets:234` — `请输入标签名称`
- `pages/TagsPage.ets:250` — `已新建标签：`
- `pages/TagsPage.ets:255` — `新建失败：服务端未返回 id`
- `pages/TagsPage.ets:259` — `新建失败：`
- `pages/TagsPage.ets:268` — `新建标签`
- `pages/TagsPage.ets:277` — `关闭`
- `pages/TagsPage.ets:284` — `标签名称`
- `pages/TagsPage.ets:301` — `创建中…`
- `pages/TagsPage.ets:301` — `创建`
- `pages/TagsPage.ets:313` — `名称为空，先输入再创建`
- `pages/TagsPage.ets:383` — `刷新失败：`
- `pages/TagsPage.ets:427` — `取消全选`
- `pages/TagsPage.ets:427` — `全选`
- `pages/TagsPage.ets:428` — `编辑`
- `pages/TagsPage.ets:429` — `合并`
- `pages/TagsPage.ets:430` — `导出`
- `pages/TagsPage.ets:431` — `删除`
- `pages/TagsPage.ets:432` — `退出多选`
- `pages/TagsPage.ets:469` — `已更新`
- `pages/TagsPage.ets:469` — ` 项`
- `pages/TagsPage.ets:473` — `更新失败：`
- `pages/TagsPage.ets:486` — `已删除`
- `pages/TagsPage.ets:486` — ` 项`
- `pages/TagsPage.ets:490` — `删除失败：`
- `pages/TagsPage.ets:503` — `服务端没有返回导出文件`
- `pages/TagsPage.ets:510` — `已保存到：`
- `pages/TagsPage.ets:510` — `保存失败：`
- `pages/TagsPage.ets:513` — `导出失败：`
- `pages/TagsPage.ets:532` — ` 部`
- `pages/TagsPage.ets:536` — `加载候选失败：`
- `pages/TagsPage.ets:549` — `请选择另一个目标`
- `pages/TagsPage.ets:556` — `已合并`
- `pages/TagsPage.ets:556` — ` 项`
- `pages/TagsPage.ets:560` — `合并失败：`
- `pages/TagsPage.ets:573` — `共`
- `pages/TagsPage.ets:573` — ` 个`
- `pages/TagsPage.ets:600` — `搜索标签名`
- `pages/TagsPage.ets:654` — `收起`
- `pages/TagsPage.ets:654` — `新建`
- `pages/TagsPage.ets:675` — `下拉刷新列表`
- `pages/TagsPage.ets:702` — ` 部短片`
- `pages/TagsPage.ets:789` — `合并到`
- `pages/TagsPage.ets:809` — `删除`
- `pages/TagsPage.ets:809` — ` 项`
- `pages/TagsPage.ets:813` — `删除后不可撤销，确认继续？`
- `pages/TagsPage.ets:818` — `取消`
- `pages/TagsPage.ets:828` — `删除中…`
- `pages/TagsPage.ets:828` — `删除`

### `pages/PerformerListPage.ets`（47 处）

- `pages/PerformerListPage.ets:72` — `名字`
- `pages/PerformerListPage.ets:73` — `参演数`
- `pages/PerformerListPage.ets:74` — `最近更新`
- `pages/PerformerListPage.ets:75` — `评分`
- `pages/PerformerListPage.ets:230` — `加载失败：`
- `pages/PerformerListPage.ets:298` — `加载失败：`
- `pages/PerformerListPage.ets:307` — ` 部`
- `pages/PerformerListPage.ets:316` — `暂无资料`
- `pages/PerformerListPage.ets:377` — `（无名）`
- `pages/PerformerListPage.ets:418` — `搜索演员名`
- `pages/PerformerListPage.ets:466` — `共`
- `pages/PerformerListPage.ets:466` — ` 人`
- `pages/PerformerListPage.ets:534` — `取消全选`
- `pages/PerformerListPage.ets:534` — `全选`
- `pages/PerformerListPage.ets:535` — `编辑`
- `pages/PerformerListPage.ets:536` — `合并`
- `pages/PerformerListPage.ets:537` — `导出`
- `pages/PerformerListPage.ets:538` — `删除`
- `pages/PerformerListPage.ets:539` — `退出多选`
- `pages/PerformerListPage.ets:576` — `已更新`
- `pages/PerformerListPage.ets:576` — ` 项`
- `pages/PerformerListPage.ets:580` — `更新失败：`
- `pages/PerformerListPage.ets:596` — ` 部`
- `pages/PerformerListPage.ets:601` — `加载候选失败：`
- `pages/PerformerListPage.ets:614` — `请选择另一个目标`
- `pages/PerformerListPage.ets:621` — `已合并`
- `pages/PerformerListPage.ets:621` — ` 项`
- `pages/PerformerListPage.ets:625` — `合并失败：`
- `pages/PerformerListPage.ets:638` — `已删除`
- `pages/PerformerListPage.ets:638` — ` 项`
- `pages/PerformerListPage.ets:642` — `删除失败：`
- `pages/PerformerListPage.ets:655` — `服务端没有返回导出文件`
- `pages/PerformerListPage.ets:662` — `已保存到：`
- `pages/PerformerListPage.ets:662` — `保存失败：`
- `pages/PerformerListPage.ets:665` — `导出失败：`
- `pages/PerformerListPage.ets:677` — `加载中…`
- `pages/PerformerListPage.ets:678` — `共`
- `pages/PerformerListPage.ets:678` — ` 人`
- `pages/PerformerListPage.ets:725` — `下拉刷新列表`
- `pages/PerformerListPage.ets:737` — `加载中…`
- `pages/PerformerListPage.ets:807` — `合并到`
- `pages/PerformerListPage.ets:827` — `删除`
- `pages/PerformerListPage.ets:827` — ` 个演员`
- `pages/PerformerListPage.ets:831` — `删除后不可撤销，确认继续？`
- `pages/PerformerListPage.ets:836` — `取消`
- `pages/PerformerListPage.ets:846` — `删除中…`
- `pages/PerformerListPage.ets:846` — `删除`

### `pages/GroupsPage.ets`（40 处）

- `pages/GroupsPage.ets:196` — `加载失败：`
- `pages/GroupsPage.ets:212` — `请输入集合名称`
- `pages/GroupsPage.ets:223` — `已新建集合：`
- `pages/GroupsPage.ets:227` — `新建失败：`
- `pages/GroupsPage.ets:244` — `（未命名）`
- `pages/GroupsPage.ets:259` — ` 部短片`
- `pages/GroupsPage.ets:294` — `新建集合`
- `pages/GroupsPage.ets:297` — `名称`
- `pages/GroupsPage.ets:298` — `集合名称`
- `pages/GroupsPage.ets:320` — `取消`
- `pages/GroupsPage.ets:335` — `创建中…`
- `pages/GroupsPage.ets:335` — `创建`
- `pages/GroupsPage.ets:407` — `刷新失败：`
- `pages/GroupsPage.ets:476` — `取消全选`
- `pages/GroupsPage.ets:476` — `全选`
- `pages/GroupsPage.ets:477` — `编辑`
- `pages/GroupsPage.ets:478` — `导出`
- `pages/GroupsPage.ets:479` — `删除`
- `pages/GroupsPage.ets:480` — `退出多选`
- `pages/GroupsPage.ets:511` — `已更新`
- `pages/GroupsPage.ets:511` — ` 项`
- `pages/GroupsPage.ets:515` — `更新失败：`
- `pages/GroupsPage.ets:528` — `已删除`
- `pages/GroupsPage.ets:528` — ` 项`
- `pages/GroupsPage.ets:532` — `删除失败：`
- `pages/GroupsPage.ets:545` — `服务端没有返回导出文件`
- `pages/GroupsPage.ets:552` — `已保存到：`
- `pages/GroupsPage.ets:552` — `保存失败：`
- `pages/GroupsPage.ets:555` — `导出失败：`
- `pages/GroupsPage.ets:566` — `共`
- `pages/GroupsPage.ets:566` — ` 个`
- `pages/GroupsPage.ets:593` — `搜索集合名`
- `pages/GroupsPage.ets:646` — `＋ 新建`
- `pages/GroupsPage.ets:663` — `下拉刷新列表`
- `pages/GroupsPage.ets:807` — `删除`
- `pages/GroupsPage.ets:807` — ` 个合集`
- `pages/GroupsPage.ets:811` — `删除后不可撤销，确认继续？`
- `pages/GroupsPage.ets:816` — `取消`
- `pages/GroupsPage.ets:826` — `删除中…`
- `pages/GroupsPage.ets:826` — `删除`

### `pages/StudioListPage.ets`（38 处）

- `pages/StudioListPage.ets:214` — `请输入工作室名称`
- `pages/StudioListPage.ets:222` — `新建失败`
- `pages/StudioListPage.ets:224` — `已新建：`
- `pages/StudioListPage.ets:232` — `新建失败：`
- `pages/StudioListPage.ets:296` — `刷新失败：`
- `pages/StudioListPage.ets:353` — `取消全选`
- `pages/StudioListPage.ets:353` — `全选`
- `pages/StudioListPage.ets:354` — `编辑`
- `pages/StudioListPage.ets:355` — `导出`
- `pages/StudioListPage.ets:356` — `删除`
- `pages/StudioListPage.ets:357` — `退出多选`
- `pages/StudioListPage.ets:392` — `已更新`
- `pages/StudioListPage.ets:392` — ` 项`
- `pages/StudioListPage.ets:396` — `更新失败：`
- `pages/StudioListPage.ets:409` — `已删除`
- `pages/StudioListPage.ets:409` — ` 项`
- `pages/StudioListPage.ets:413` — `删除失败：`
- `pages/StudioListPage.ets:426` — `服务端没有返回导出文件`
- `pages/StudioListPage.ets:433` — `已保存到：`
- `pages/StudioListPage.ets:433` — `保存失败：`
- `pages/StudioListPage.ets:436` — `导出失败：`
- `pages/StudioListPage.ets:448` — `共`
- `pages/StudioListPage.ets:448` — ` 个`
- `pages/StudioListPage.ets:476` — `搜索工作室名`
- `pages/StudioListPage.ets:533` — `收起`
- `pages/StudioListPage.ets:533` — `新建`
- `pages/StudioListPage.ets:545` — `下拉刷新列表`
- `pages/StudioListPage.ets:662` — `新建工作室`
- `pages/StudioListPage.ets:670` — `关闭`
- `pages/StudioListPage.ets:676` — `输入工作室名称`
- `pages/StudioListPage.ets:690` — `创建中…`
- `pages/StudioListPage.ets:690` — `创建`
- `pages/StudioListPage.ets:729` — `删除`
- `pages/StudioListPage.ets:729` — ` 项`
- `pages/StudioListPage.ets:733` — `删除后不可撤销，确认继续？`
- `pages/StudioListPage.ets:738` — `取消`
- `pages/StudioListPage.ets:748` — `删除中…`
- `pages/StudioListPage.ets:748` — `删除`

### `pages/FavoritesPage.ets`（36 处）

- `pages/FavoritesPage.ets:46` — `收藏时间`
- `pages/FavoritesPage.ets:68` — `短片`
- `pages/FavoritesPage.ets:68` — `演员`
- `pages/FavoritesPage.ets:68` — `工作室`
- `pages/FavoritesPage.ets:317` — `加载失败：`
- `pages/FavoritesPage.ets:354` — `加载失败：`
- `pages/FavoritesPage.ets:423` — `加载失败：`
- `pages/FavoritesPage.ets:501` — `加载失败：`
- `pages/FavoritesPage.ets:536` — `加载失败：`
- `pages/FavoritesPage.ets:640` — `未知工作室`
- `pages/FavoritesPage.ets:709` — `字幕`
- `pages/FavoritesPage.ets:722` — `（无标题）`
- `pages/FavoritesPage.ets:810` — `（未命名）`
- `pages/FavoritesPage.ets:818` — `作品`
- `pages/FavoritesPage.ets:870` — ` 部`
- `pages/FavoritesPage.ets:881` — `（未命名）`
- `pages/FavoritesPage.ets:891` — ` 部作品`
- `pages/FavoritesPage.ets:943` — `最新添加`
- `pages/FavoritesPage.ets:944` — `最新`
- `pages/FavoritesPage.ets:946` — `最早添加`
- `pages/FavoritesPage.ets:947` — `最早`
- `pages/FavoritesPage.ets:949` — `评分最高`
- `pages/FavoritesPage.ets:950` — `评分`
- `pages/FavoritesPage.ets:952` — `标题`
- `pages/FavoritesPage.ets:953` — `标题`
- `pages/FavoritesPage.ets:955` — `时长`
- `pages/FavoritesPage.ets:956` — `时长`
- `pages/FavoritesPage.ets:968` — `共`
- `pages/FavoritesPage.ets:968` — ` 部`
- `pages/FavoritesPage.ets:1048` — `刷新`
- `pages/FavoritesPage.ets:1065` — `下拉刷新收藏`
- `pages/FavoritesPage.ets:1077` — `加载中…`
- `pages/FavoritesPage.ets:1122` — `在演员详情页点右上角星标即可收藏`
- `pages/FavoritesPage.ets:1143` — `加载中…`
- `pages/FavoritesPage.ets:1184` — `刷新`
- `pages/FavoritesPage.ets:1213` — `加载中…`

### `pages/ServerSettingsPage.ets`（26 处）

- `pages/ServerSettingsPage.ets:97` — `请至少填写一个地址`
- `pages/ServerSettingsPage.ets:101` — `测试中…`
- `pages/ServerSettingsPage.ets:107` — `连接成功，Stash 版本`
- `pages/ServerSettingsPage.ets:109` — `连接失败：`
- `pages/ServerSettingsPage.ets:116` — `请至少填写一个地址`
- `pages/ServerSettingsPage.ets:134` — `已保存，后续请求立即使用新配置`
- `pages/ServerSettingsPage.ets:135` — `服务器设置已保存`
- `pages/ServerSettingsPage.ets:137` — `保存失败：`
- `pages/ServerSettingsPage.ets:165` — `服务器设置`
- `pages/ServerSettingsPage.ets:166` — `当前档案：`
- `pages/ServerSettingsPage.ets:166` — `尚未配置档案`
- `pages/ServerSettingsPage.ets:173` — `连接`
- `pages/ServerSettingsPage.ets:174` — `内网地址`
- `pages/ServerSettingsPage.ets:178` — `外网地址`
- `pages/ServerSettingsPage.ets:182` — `Stash 设置 → 安全 → API Key`
- `pages/ServerSettingsPage.ets:189` — `请求`
- `pages/ServerSettingsPage.ets:190` — `超时（秒）`
- `pages/ServerSettingsPage.ets:194` — `普通请求使用该超时；扫描 / 刮削等长任务仍按自身超时执行。`
- `pages/ServerSettingsPage.ets:200` — `校验服务器证书（TLS）`
- `pages/ServerSettingsPage.ets:203` — `使用系统 CA 校验证书，推荐开启`
- `pages/ServerSettingsPage.ets:204` — `已关闭校验，自签名证书可用；存在中间人风险`
- `pages/ServerSettingsPage.ets:220` — `测试中…`
- `pages/ServerSettingsPage.ets:220` — `测试连接`
- `pages/ServerSettingsPage.ets:231` — `保存中…`
- `pages/ServerSettingsPage.ets:231` — `保存`
- `pages/ServerSettingsPage.ets:251` — `保存后不需要重新登录，新的地址 / 密钥 / 超时 / TLS 设置会立即用于后续请求。`

### `pages/SearchPage.ets`（24 处）

- `pages/SearchPage.ets:144` — `搜索失败：`
- `pages/SearchPage.ets:159` — ` 部`
- `pages/SearchPage.ets:159` — `合集`
- `pages/SearchPage.ets:173` — `（无标题）`
- `pages/SearchPage.ets:184` — `短片`
- `pages/SearchPage.ets:202` — `查看全部 ›`
- `pages/SearchPage.ets:312` — `搜索历史`
- `pages/SearchPage.ets:322` — `清空`
- `pages/SearchPage.ets:356` — `输入关键词，一次搜遍短片、演员、工作室、标签和合集`
- `pages/SearchPage.ets:373` — `短片 / 演员 / 工作室 / 标签 / 合集`
- `pages/SearchPage.ets:383` — `搜索全部`
- `pages/SearchPage.ets:426` — `搜索中…`
- `pages/SearchPage.ets:446` — `没有找到相关内容`
- `pages/SearchPage.ets:454` — `短片`
- `pages/SearchPage.ets:460` — `演员`
- `pages/SearchPage.ets:462` — ` 部`
- `pages/SearchPage.ets:462` — `演员`
- `pages/SearchPage.ets:467` — `工作室`
- `pages/SearchPage.ets:469` — ` 部`
- `pages/SearchPage.ets:469` — `工作室`
- `pages/SearchPage.ets:474` — `标签`
- `pages/SearchPage.ets:476` — ` 部`
- `pages/SearchPage.ets:476` — `标签`
- `pages/SearchPage.ets:481` — `合集`

### `pages/SceneFilterPage.ets`（22 处）

- `pages/SceneFilterPage.ets:123` — `已存在同名筛选「`
- `pages/SceneFilterPage.ets:123` — `」，覆盖它的条件？`
- `pages/SceneFilterPage.ets:166` — `删除已保存的筛选「`
- `pages/SceneFilterPage.ets:239` — ` · 已选`
- `pages/SceneFilterPage.ets:477` — `已显示前`
- `pages/SceneFilterPage.ets:477` — ` 个，共`
- `pages/SceneFilterPage.ets:478` — ` 个；上面输入关键字可缩小范围`
- `pages/SceneFilterPage.ets:505` — `已选`
- `pages/SceneFilterPage.ets:505` — ` 项条件`
- `pages/SceneFilterPage.ets:661` — `< 10 分钟`
- `pages/SceneFilterPage.ets:665` — `10 - 30 分钟`
- `pages/SceneFilterPage.ets:669` — `30 - 60 分钟`
- `pages/SceneFilterPage.ets:673` — `> 60 分钟`
- `pages/SceneFilterPage.ets:705` — `近 7 天`
- `pages/SceneFilterPage.ets:709` — `近 30 天`
- `pages/SceneFilterPage.ets:713` — `近 1 年`
- `pages/SceneFilterPage.ets:723` — `输入工作室 / 演员 / 标签名称`
- `pages/SceneFilterPage.ets:776` — `搜索中…`
- `pages/SceneFilterPage.ets:785` — `加载选项…`
- `pages/SceneFilterPage.ets:799` — `工作室`
- `pages/SceneFilterPage.ets:818` — `演员`
- `pages/SceneFilterPage.ets:837` — `标签`

### `pages/DataExportPage.ets`（20 处）

- `pages/DataExportPage.ets:43` — `短片`
- `pages/DataExportPage.ets:44` — `演员`
- `pages/DataExportPage.ets:45` — `工作室`
- `pages/DataExportPage.ets:46` — `标签`
- `pages/DataExportPage.ets:47` — `合集`
- `pages/DataExportPage.ets:48` — `图库`
- `pages/DataExportPage.ets:49` — `图片`
- `pages/DataExportPage.ets:107` — `正在生成导出包…`
- `pages/DataExportPage.ets:113` — `服务端没有返回导出文件`
- `pages/DataExportPage.ets:115` — `正在下载…`
- `pages/DataExportPage.ets:121` — `已保存到：`
- `pages/DataExportPage.ets:124` — `保存失败：`
- `pages/DataExportPage.ets:128` — `导出失败：`
- `pages/DataExportPage.ets:140` — `服务端生成导出包，下载到手机保存`
- `pages/DataExportPage.ets:148` — `导出内容`
- `pages/DataExportPage.ets:158` — `包含关联对象`
- `pages/DataExportPage.ets:161` — `例如演员关联的标签、工作室等`
- `pages/DataExportPage.ets:182` — `导出中…`
- `pages/DataExportPage.ets:182` — `开始导出`
- `pages/DataExportPage.ets:204` — `说明：导出由 Stash 服务端生成（exportObjects），客户端只负责下载与保存。图库 / 图片相关导出需要服务端已启用对应内容。`

### `common/Sorts.ets`（19 处）

- `common/Sorts.ets:20` — `名称`
- `common/Sorts.ets:21` — `添加时间`
- `common/Sorts.ets:22` — `短片数`
- `common/Sorts.ets:23` — `评分`
- `common/Sorts.ets:28` — `名称`
- `common/Sorts.ets:29` — `添加时间`
- `common/Sorts.ets:30` — `短片数`
- `common/Sorts.ets:35` — `名称`
- `common/Sorts.ets:36` — `日期`
- `common/Sorts.ets:37` — `添加时间`
- `common/Sorts.ets:42` — `名称`
- `common/Sorts.ets:43` — `添加时间`
- `common/Sorts.ets:44` — `短片数`
- `common/Sorts.ets:45` — `评分`
- `common/Sorts.ets:50` — `收藏时间`
- `common/Sorts.ets:51` — `最新`
- `common/Sorts.ets:52` — `评分`
- `common/Sorts.ets:53` — `标题`
- `common/Sorts.ets:54` — `时长`

### `components/BatchEditSheet.ets`（18 处）

- `components/BatchEditSheet.ets:50` — `批量编辑`
- `components/BatchEditSheet.ets:50` — ` 项）`
- `components/BatchEditSheet.ets:73` — `收藏`
- `components/BatchEditSheet.ets:79` — `设为收藏`
- `components/BatchEditSheet.ets:82` — `取消收藏`
- `components/BatchEditSheet.ets:85` — `不改动`
- `components/BatchEditSheet.ets:93` — `评分`
- `components/BatchEditSheet.ets:99` — `不改动`
- `components/BatchEditSheet.ets:117` — `清除评分`
- `components/BatchEditSheet.ets:125` — `整理状态`
- `components/BatchEditSheet.ets:131` — `不改动`
- `components/BatchEditSheet.ets:134` — `标记已整理`
- `components/BatchEditSheet.ets:137` — `标记未整理`
- `components/BatchEditSheet.ets:152` — `未选择改动`
- `components/BatchEditSheet.ets:152` — `将应用到选中项`
- `components/BatchEditSheet.ets:156` — `取消`
- `components/BatchEditSheet.ets:166` — `处理中…`
- `components/BatchEditSheet.ets:166` — `应用`

### `pages/StatsPage.ets`（18 处）

- `pages/StatsPage.ets:85` — ` 小时`
- `pages/StatsPage.ets:85` — ` 分`
- `pages/StatsPage.ets:87` — ` 分钟`
- `pages/StatsPage.ets:102` — `未能获取统计数据`
- `pages/StatsPage.ets:106` — `短片数量`
- `pages/StatsPage.ets:107` — `短片总大小`
- `pages/StatsPage.ets:108` — `短片总时长`
- `pages/StatsPage.ets:109` — `图片数量`
- `pages/StatsPage.ets:110` — `图库数量`
- `pages/StatsPage.ets:111` — `演员数量`
- `pages/StatsPage.ets:112` — `工作室数量`
- `pages/StatsPage.ets:113` — `集合数量`
- `pages/StatsPage.ets:114` — `标签数量`
- `pages/StatsPage.ets:115` — `累计播放次数`
- `pages/StatsPage.ets:116` — `累计播放时长`
- `pages/StatsPage.ets:117` — `已看短片数`
- `pages/StatsPage.ets:121` — `加载失败：`
- `pages/StatsPage.ets:146` — `媒体库汇总`

### `pages/HomePage.ets`（16 处）

- `pages/HomePage.ets:80` — `主页`
- `pages/HomePage.ets:80` — `短片`
- `pages/HomePage.ets:80` — `收藏`
- `pages/HomePage.ets:80` — `资料库`
- `pages/HomePage.ets:80` — `设置`
- `pages/HomePage.ets:226` — `未知工作室`
- `pages/HomePage.ets:295` — `（无标题）`
- `pages/HomePage.ets:325` — `已看`
- `pages/HomePage.ets:328` — `已整理`
- `pages/HomePage.ets:331` — `字幕`
- `pages/HomePage.ets:347` — `查看详情`
- `pages/HomePage.ets:419` — `字幕`
- `pages/HomePage.ets:439` — `（无标题）`
- `pages/HomePage.ets:466` — `鸿蒙原生 · 液态玻璃`
- `pages/HomePage.ets:488` — `重试`
- `pages/HomePage.ets:518` — `最近添加`

### `pages/PluginsPage.ets`（12 处）

- `pages/PluginsPage.ets:89` — ` 个插件 ·`
- `pages/PluginsPage.ets:90` — ` 个任务`
- `pages/PluginsPage.ets:92` — `加载失败：`
- `pages/PluginsPage.ets:111` — `切换失败：`
- `pages/PluginsPage.ets:121` — `正在运行`
- `pages/PluginsPage.ets:125` — ` 已执行`
- `pages/PluginsPage.ets:127` — `运行失败：`
- `pages/PluginsPage.ets:135` — `(未命名)`
- `pages/PluginsPage.ets:178` — `运行`
- `pages/PluginsPage.ets:209` — `插件`
- `pages/PluginsPage.ets:215` — `任务`
- `pages/PluginsPage.ets:219` — `这个 Stash 没有可运行的插件任务`

### `api/StashApi.ets`（10 处）

- `api/StashApi.ets:271` — `[NetHealth] 连续链路失败:`
- `api/StashApi.ets:512` — `网络错误:`
- `api/StashApi.ets:1031` — `创建收藏标签失败：服务端未返回结果`
- `api/StashApi.ets:1035` — `创建收藏标签失败：服务端未返回标签`
- `api/StashApi.ets:1040` — `创建收藏标签失败：没有返回标签 ID`
- `api/StashApi.ets:1471` — `读取待整理计数失败：服务端未返回结果`
- `api/StashApi.ets:1850` — `写入失败`
- `api/StashApi.ets:1870` — `写入失败`
- `api/StashApi.ets:2731` — `请至少选择一个识别来源`
- `api/StashApi.ets:3097` — `导出失败`

### `pages/LockPage.ets`（10 处）

- `pages/LockPage.ets:17` — `需要验证身份才能继续`
- `pages/LockPage.ets:24` — `此设备未录入人脸或指纹`
- `pages/LockPage.ets:47` — `正在验证…`
- `pages/LockPage.ets:48` — `解锁 StashSift`
- `pages/LockPage.ets:51` — `验证通过`
- `pages/LockPage.ets:89` — `验证中…`
- `pages/LockPage.ets:89` — `点击验证身份`
- `pages/LockPage.ets:89` — `设备不支持`
- `pages/LockPage.ets:99` — `可在「设置 → 生物识别锁」中关闭`
- `pages/LockPage.ets:108` — `直接进入`

### `components/PickerSheet.ets`（8 处）

- `components/PickerSheet.ets:75` — `搜索`
- `components/PickerSheet.ets:95` — `没有可选项`
- `components/PickerSheet.ets:111` — `（无名）`
- `components/PickerSheet.ets:147` — `已选 1 项`
- `components/PickerSheet.ets:147` — `请选择目标`
- `components/PickerSheet.ets:151` — `取消`
- `components/PickerSheet.ets:161` — `处理中…`
- `components/PickerSheet.ets:161` — `确定`

### `pages/Index.ets`（6 处）

- `pages/Index.ets:51` — `超薄材质，透明感最强，适合浮层提示`
- `pages/Index.ets:52` — `薄材质，轻微模糊，适合列表项`
- `pages/Index.ets:53` — `常规玻璃卡片，模糊与透明平衡`
- `pages/Index.ets:54` — `厚重材质，模糊感强，适合主卡片`
- `pages/Index.ets:55` — `最厚材质，近似毛玻璃，适合弹窗背景`
- `pages/Index.ets:70` — `内容区`

### `pages/ReleasesPage.ets`（6 处）

- `pages/ReleasesPage.ets:109` — `加载失败：`
- `pages/ReleasesPage.ets:111` — `联网刷新失败，显示本地缓存：`
- `pages/ReleasesPage.ets:165` — `复制链接`
- `pages/ReleasesPage.ets:183` — `当前版本`
- `pages/ReleasesPage.ets:232` — `本地缓存`
- `pages/ReleasesPage.ets:250` — `重试`

### `pages/ScrapeHubPage.ets`（5 处）

- `pages/ScrapeHubPage.ets:80` — `抓取 / 补充短片元数据`
- `pages/ScrapeHubPage.ets:91` — `按名称或 URL 抓取元数据，可写回指定短片`
- `pages/ScrapeHubPage.ets:94` — `按 Fantia 作品 ID 单独刮削`
- `pages/ScrapeHubPage.ets:96` — `批量识别`
- `pages/ScrapeHubPage.ets:97` — `按刮削器 / Stash-box 顺序自动匹配短片`

### `common/BatchQueue.ets`（3 处）

- `common/BatchQueue.ets:104` — `全部完成`
- `common/BatchQueue.ets:120` — `服务器档案已切换，任务中止`
- `common/BatchQueue.ets:134` — `已取消`

### `common/Biometric.ets`（3 处）

- `common/Biometric.ets:29` — `取消`
- `common/Biometric.ets:37` — `认证未通过（`
- `common/Biometric.ets:43` — `无法启动生物识别：`

### `models/SceneFilter.ets`（3 处）

- `models/SceneFilter.ets:164` — `未设置筛选`
- `models/SceneFilter.ets:166` — `已启用`
- `models/SceneFilter.ets:166` — ` 项条件`

### `pages/LoginPage.ets`（3 处）

- `pages/LoginPage.ets:93` — `连接成功，Stash 版本`
- `pages/LoginPage.ets:96` — `连接失败：`
- `pages/LoginPage.ets:170` — `点击 Stash 设置获取`

### `common/Exporter.ets`（2 处）

- `common/Exporter.ets:52` — `服务器没有返回文件内容`
- `common/Exporter.ets:60` — `已取消保存`

### `components/SortBar.ets`（2 处）

- `components/SortBar.ets:71` — `↓ 降序`
- `components/SortBar.ets:71` — `↑ 升序`

### `components/StarRating.ets`（2 处）

- `components/StarRating.ets:42` — `未评分`
- `components/StarRating.ets:42` — ` 星`

### `pages/DiagnosticsPage.ets`（2 处）

- `pages/DiagnosticsPage.ets:99` — `服务端没有返回版本`
- `pages/DiagnosticsPage.ets:406` — `发起任意 GraphQL 请求后，这里会按 operation 汇总`

### `pages/LibraryPage.ets`（2 处）

- `pages/LibraryPage.ets:115` — `计数加载失败：`
- `pages/LibraryPage.ets:120` — `重试`

### `components/BatchSelectBar.ets`（1 处）

- `components/BatchSelectBar.ets:34` — `已选`

### `pages/ScraperStorePage.ets`（1 处）

- `pages/ScraperStorePage.ets:242` — `超时`

### `pages/StashTasksPage.ets`（1 处）

- `pages/StashTasksPage.ets:169` — `sort failed, keep原始顺序`

---

## v1.0.71 复核接线台账（补记）

基线 `e6495a1`（v1.0.70/870）→ v1.0.71/871。本轮按成本优先只做「表里已有英译、只差接线」的一批，
其余硬编码中文仍留在下方清单 B 中，按类别推进。

### 一、表里已有英译，只差接线（本轮已接线）

| 基线 文件:行号 | 原中文串 | L10n key | 类别 |
|---|---|---|---|
| `components/BatchEditSheet.ets:50` | `批量编辑` + 计数拼接 | 整句模板 `批量编辑（{0} 项）` / 无计数时 `批量编辑` | 表里已有英译，只差接线（计数拼接顺带模板化） |
| `components/BatchEditSheet.ets:79` | `设为收藏` | `设为收藏` | 表里已有英译，只差接线 |
| `components/BatchEditSheet.ets:82` | `取消收藏` | `取消收藏` | 表里已有英译，只差接线 |
| `components/BatchEditSheet.ets:85`（及同文件 :99/:131） | `不改动` | `不改动` | 表里已有英译，只差接线 |
| `components/BatchEditSheet.ets:117` | `清除评分` | `清除评分` | 表里已有英译，只差接线 |
| `components/BatchEditSheet.ets:166` | `处理中…` / `应用` | `处理中…` / `应用` | 表里已有英译，只差接线 |
| `components/PickerSheet.ets:147` | `请选择目标`（及同句 `已选 1 项`） | `请选择目标` / 新增 `已选 1 项` | 表里已有英译，只差接线 |
| `components/PickerSheet.ets:161` | 实际为 `处理中…` / `确定`（评审旧快照记为「取消选择」，该文件无此串） | `处理中…` / 新增 `确定`；:151 `取消` 已接线 | 表里已有英译，只差接线 |
| `pages/DataExportPage.ets:148` | `导出内容` | `导出内容` | 表里已有英译，只差接线 |
| `pages/DataExportPage.ets:182` | `开始导出` / `导出中…` | `开始导出` / `导出中…` | 表里已有英译，只差接线 |
| `pages/PerformerListPage.ets:807` | `合并到` | `合并到` | 表里已有英译，只差接线 |
| `pages/SceneListPage.ets:622` | `合并到` | `合并到` | 表里已有英译，只差接线 |
| `pages/SceneListPage.ets:1466` | `全选` | `全选` | 表里已有英译，只差接线 |
| `pages/SceneListPage.ets:1469` | `取消选择` | `取消选择` | 表里已有英译，只差接线 |
| `pages/SceneListPage.ets:1826` | `应用` / `合并` | `应用`（`合并` 新增 EN/JA 条目） | 表里已有英译，只差接线 |
| `pages/SearchPage.ets:202` | `查看全部 ›` | `查看全部 ›` | 表里已有英译，只差接线 |
| `pages/SearchPage.ets:312` | `搜索历史` | `搜索历史` | 表里已有英译，只差接线 |
| `pages/SearchPage.ets:383` | `搜索全部` | `搜索全部` | 表里已有英译，只差接线 |
| `pages/SearchPage.ets:446` | `没有找到相关内容` | `没有找到相关内容` | 表里已有英译，只差接线 |
| `pages/SettingsPage.ets:868` | `查看项目与下载更新` | `查看项目与下载更新` | 表里已有英译，只差接线 |
| `pages/ScanPage.ets:165` | `已提交` | `已提交` | 表里已有英译，只差接线 |
| `api/StashApi.ets:3097` | `导出失败` | `导出失败` | 表里已有英译，只差接线 |
| `pages/GroupDetailPage.ets:434` | `已保存` | `已保存` | 表里已有英译，只差接线 |
| `pages/TagDetailPage.ets:292` | `已保存` | `已保存` | 表里已有英译，只差接线 |
| `pages/TagsPage.ets:789` | `合并到` | `合并到` | 表里已有英译，只差接线 |

> 说明：`pages/TagDetailPage.ets:507` 评审记为 `版本`，当前基线该位置是注释（全文件已无裸 `'版本'` 字面量），无需接线。

### 二、顺手模板化的全角标点拼接（本轮完成）

| 基线 文件:行号 | 原写法 | 现在（整句模板 key，EN 半角 / JA 全角） |
|---|---|---|
| `pages/DiagnosticsPage.ets:235` | `L10n.translate('成功率') + ' ' + n + '%'` | `成功率 {0}%`（EN `Success rate {0}%` / JA `成功率 {0}%`） |
| `pages/DiagnosticsPage.ets:238` | `L10n.translate('平均/最大') + ' ' + avg + ' / ' + max + ' ms'` | `平均/最大 {0} / {1} ms`（EN `Avg / Max {0} / {1} ms` / JA `平均/最大 {0} / {1} ms`） |
| `pages/SettingsPage.ets:162` | `'已切换到「' + name + '」'` | `已切换到「{0}」`（EN `Switched to "{0}"` / JA `「{0}」に切り替えました`） |
| `pages/SettingsPage.ets:191` | `'已改名为「' + name + '」'` | `已改名为「{0}」`（EN `Renamed to "{0}"` / JA `「{0}」に名前を変更しました`） |
| `pages/SettingsPage.ets:217` | `'已删除「' + name + '」'` | `已删除「{0}」`（EN `Deleted "{0}"` / JA `「{0}」を削除しました`） |

### 三、全角标点字面量拼接，需整句模板化（本轮不做，留待后续批次）

| 基线 文件:行号 | 现状 |
|---|---|
| `api/StashApi.ets:523` | `'HTTP ' + code + '：' + text` |
| `common/Biometric.ets:37` | `'认证未通过（' + code + '）'` |
| `components/BatchEditSheet.ets:50` | 已随本轮 26 处接线一并整句模板化（见上表） |
| `pages/GroupDetailPage.ets:966` | `'（' + count + '）'` 拼接 |
| `pages/SceneDetailPage.ets:937` | `'；' + source + '：' + message` 拼接 |
| `pages/SceneDetailPage.ets:1232` | `'，' + n + ' 个名字库里没有'` 拼接 |
| `pages/SceneDetailPage.ets:1235` | `'，' + n + ' 个查询失败（可重试）'` 拼接 |
| `pages/SceneDetailPage.ets:2100` | `'（' + count + '）'` 拼接 |
| `pages/SceneDetailPage.ets:2175` | `'选择集合（' + count + '）'` 拼接 |
| `pages/StudioDetailPage.ets:190` | `'作品 (' + n + ') · 搜索「' + kw + '」'` 拼接 |
| `pages/StudioDetailPage.ets:491` | `'选择父工作室（' + count + '）'` 拼接 |
| `pages/PerformerDetailPage.ets:242` | `'参演短片 (' + n + ') · 搜索「' + kw + '」'` 拼接 |
| `pages/FantiaPage.ets:126` | `'投稿/' + '商品' + '」'` 拼接 |
| `pages/PerformerScrapePage.ets:450` | `'；' + source + '：' + message` 拼接 |

### 四、11 个纯死 key 处置对照表

以下 key 在 `src/main` 中已无任何精确引用；本轮从 EN / JA 两表同步删除，保持两表 key 集合一致。

| key | EN | JA | 处置 |
|---|---|---|---|
| `等待完成…` | `Waiting…` | `完了待ち…` | 已从 EN/JA 两表删除 |
| `保存失败` | `Save failed` | `保存失敗` | 已从 EN/JA 两表删除（真正使用的是 `保存失败：{0}` 等整句） |
| `导出所选` | `Export selected` | `選択項目を書き出し` | 已从 EN/JA 两表删除 |
| `搜索失败` | `Search failed` | `検索失敗` | 已从 EN/JA 两表删除 |
| `最近失败` | `Last failure` | `直近の失敗` | 已从 EN/JA 两表删除（已用 `最近失败：{0}`） |
| `服务端` | `Server` | `サーバー` | 已从 EN/JA 两表删除 |
| `操作` | `Operation` | `操作` | 已从 EN/JA 两表删除 |
| `次数` | `Count` | `回数` | 已从 EN/JA 两表删除（已用 `{0} 次`） |
| `版本` | `Version` | `バージョン` | 已从 EN/JA 两表删除 |
| `诊断` | `Diagnostics` | `診断` | 已从 EN/JA 两表删除（页面用的是 `网络诊断` / `诊断` 以外的实际 key） |
| `次` | `times` | `回` | 已从 EN/JA 两表删除（已用 `{0} 次`） |

另：原 `成功率`、`平均/最大` 两个旧 key 在 `DiagnosticsPage` 改为整句模板后也不再被引用，已随本轮从两表删除。
