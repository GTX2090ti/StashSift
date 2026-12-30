# StashSift — 硬编码中文清单

- 本文件由 `python tools/gen-hardcoded-cn-report.py` 自动生成，请勿手改；在 `native/` 下运行即可刷新。
- 扫描范围：`entry/src/main/ets/**/*.ets`（排除 `settings/L10nTables.ets` 与 `common/L10nKeys.ets`，前者是词表、后者是集中常量）。
- 扫描口径：状态机剥离 `//` 与 `/* ... */` 注释后提取所有单引号 / 双引号 / 反引号字符串字面量；取其中包含 CJK 统一表意文字（U+4E00–U+9FFF）或全角标点（U+FF00–U+FFEF，含全角括号、冒号、分号、逗号、感叹号、问号等）及全角空格（U+3000）的字面量；直接作为 `L10n.translate(...)` 参数的字面量 key 视为「已走 L10n」，不计入硬编码；其余一律计入。
- 分类口径：**独立字面量** = 该字面量不参与 `+` 拼接；**拼接行** = 该字面量是 `+` 拼接的一部分（通常需要整句模板化，如 `TextTemplate.fill(L10n.translate('…{0}…'), [...])`）。
- 说明：已接入 `L10n.translate(...)` 或 `L10N_KEY_*` 常量的文案不会再列在下面（每轮重跑本脚本即可把已接线项从清单中移除）。
- 当前：40 个文件 / 1680 处（独立字面量 1227 处 / 拼接行 453 处）。

## 一、独立字面量（按文件分组，按数量降序）

### `pages/SceneDetailPage.ets`（193 处）

- `pages/SceneDetailPage.ets:213` — `已刷新`
- `pages/SceneDetailPage.ets:215` — `刷新失败：这条已不存在`
- `pages/SceneDetailPage.ets:291` — `有`
- `pages/SceneDetailPage.ets:382` — `已标记整理`
- `pages/SceneDetailPage.ets:382` — `已取消整理`
- `pages/SceneDetailPage.ets:395` — `已标记已看`
- `pages/SceneDetailPage.ets:408` — `已清除观看记录`
- `pages/SceneDetailPage.ets:419` — `已提交生成封面`
- `pages/SceneDetailPage.ets:428` — `删除短片`
- `pages/SceneDetailPage.ets:429` — `将从资料库移除这条记录，视频文件保留。确定继续？`
- `pages/SceneDetailPage.ets:431` — `取消`
- `pages/SceneDetailPage.ets:436` — `删除`
- `pages/SceneDetailPage.ets:450` — `删除失败：服务端未返回结果`
- `pages/SceneDetailPage.ets:454` — `已删除`
- `pages/SceneDetailPage.ets:539` — `关联字段未写入（服务端未返回 id）`
- `pages/SceneDetailPage.ets:569` — `已保存`
- `pages/SceneDetailPage.ets:572` — `字段已保存，但集合关联保存失败`
- `pages/SceneDetailPage.ets:787` — `服务端没有配置 BOX 源`
- `pages/SceneDetailPage.ets:814` — `请先选择一个具体的 BOX 源（智能模式不支持提交）`
- `pages/SceneDetailPage.ets:826` — `提交完成，但服务端未返回草稿链接`
- `pages/SceneDetailPage.ets:841` — `请先选择一个具体的 BOX 源（智能模式不支持提交）`
- `pages/SceneDetailPage.ets:848` — `提交失败：服务端未确认`
- `pages/SceneDetailPage.ets:940` — `请先选择一个 BOX 源`
- `pages/SceneDetailPage.ets:944` — `请先选择一个 BOX 源`
- `pages/SceneDetailPage.ets:967` — `智能选择未找到结果：请检查短片/演员信息或手动选源`
- `pages/SceneDetailPage.ets:981` — `没有找到候选：换一个源，或确认短片信息（番号/标题）再试`
- `pages/SceneDetailPage.ets:994` — `这个 BOX 源不支持按短片刮削：换一个源再试。`
- `pages/SceneDetailPage.ets:997` — `BOX 源拒绝访问（403）：检查服务端该源的 API Key 是否有效。`
- `pages/SceneDetailPage.ets:1000` — `BOX 源没找到这条短片（404）：换一个源再试。`
- `pages/SceneDetailPage.ets:1002` — `超时`
- `pages/SceneDetailPage.ets:1003` — `刮削超时：BOX 源响应太慢，稍后重试或换一个源。`
- `pages/SceneDetailPage.ets:1006` — `刮削器返回了空结果，换一个源试试。`
- `pages/SceneDetailPage.ets:1014` — `智能选择未找到结果：请检查短片/演员信息或手动选源`
- `pages/SceneDetailPage.ets:1030` — `（无标题）`
- `pages/SceneDetailPage.ets:1175` — `写回失败：读取当前短片失败（可能已不存在）`
- `pages/SceneDetailPage.ets:1237` — `写回失败：基础字段写回失败（服务端未返回 id）`
- `pages/SceneDetailPage.ets:1307` — `关联字段写回失败（服务端未返回 id），基础字段已写入`
- `pages/SceneDetailPage.ets:1311` — `写回成功`
- `pages/SceneDetailPage.ets:1372` — `已跳过，可换一个源再刮`
- `pages/SceneDetailPage.ets:1378` — `清除刮削数据`
- `pages/SceneDetailPage.ets:1379` — `会清空这条的标题、简介、日期、番号、导演、URL、工作室、演员、标签。\n文件本身不受影响。`
- `pages/SceneDetailPage.ets:1380` — `取消`
- `pages/SceneDetailPage.ets:1382` — `清除`
- `pages/SceneDetailPage.ets:1402` — `已清除刮削数据`
- `pages/SceneDetailPage.ets:1405` — `清除失败`
- `pages/SceneDetailPage.ets:1423` — `操作失败：服务端未返回结果`
- `pages/SceneDetailPage.ets:1433` — `（已自动创建 FAVORITE 标签）`
- `pages/SceneDetailPage.ets:1434` — `已取消收藏`
- `pages/SceneDetailPage.ets:1455` — `确认合并`
- `pages/SceneDetailPage.ets:1456` — `（无标题）`
- `pages/SceneDetailPage.ets:1459` — `取消`
- `pages/SceneDetailPage.ets:1464` — `合并`
- `pages/SceneDetailPage.ets:1516` — `已合并，已刮削的这条作为主文件`
- `pages/SceneDetailPage.ets:1526` — `合并失败：服务端未返回结果`
- `pages/SceneDetailPage.ets:1550` — `已设为主文件`
- `pages/SceneDetailPage.ets:1552` — `设置失败：服务端未返回 id`
- `pages/SceneDetailPage.ets:1580` — `已收藏`
- `pages/SceneDetailPage.ets:1580` — `收藏`
- `pages/SceneDetailPage.ets:1650` — `按名称 / URL 刮削`
- `pages/SceneDetailPage.ets:1652` — `Fantia 刮削`
- `pages/SceneDetailPage.ets:1675` — `刮削中…`
- `pages/SceneDetailPage.ets:1675` — `刮削`
- `pages/SceneDetailPage.ets:1711` — `编辑短片`
- `pages/SceneDetailPage.ets:1714` — `标题`
- `pages/SceneDetailPage.ets:1715` — `标题`
- `pages/SceneDetailPage.ets:1724` — `日期`
- `pages/SceneDetailPage.ets:1736` — `编号`
- `pages/SceneDetailPage.ets:1737` — `如 ABC-123`
- `pages/SceneDetailPage.ets:1749` — `导演`
- `pages/SceneDetailPage.ets:1750` — `导演`
- `pages/SceneDetailPage.ets:1763` — `详情`
- `pages/SceneDetailPage.ets:1764` — `简介 / 备注`
- `pages/SceneDetailPage.ets:1774` — `已整理`
- `pages/SceneDetailPage.ets:1784` — `工作室`
- `pages/SceneDetailPage.ets:1814` — `选择`
- `pages/SceneDetailPage.ets:1826` — `新建`
- `pages/SceneDetailPage.ets:1862` — `选择`
- `pages/SceneDetailPage.ets:1874` — `新建`
- `pages/SceneDetailPage.ets:1910` — `选择`
- `pages/SceneDetailPage.ets:1922` — `新建`
- `pages/SceneDetailPage.ets:1959` — `+ 添加`
- `pages/SceneDetailPage.ets:1969` — `URL（每行一个）`
- `pages/SceneDetailPage.ets:1997` — `取消`
- `pages/SceneDetailPage.ets:2012` — `保存中…`
- `pages/SceneDetailPage.ets:2012` — `保存`
- `pages/SceneDetailPage.ets:2046` — `请输入名称`
- `pages/SceneDetailPage.ets:2061` — `新建工作室失败`
- `pages/SceneDetailPage.ets:2074` — `新建演员失败`
- `pages/SceneDetailPage.ets:2087` — `新建标签失败`
- `pages/SceneDetailPage.ets:2100` — `新建工作室`
- `pages/SceneDetailPage.ets:2100` — `新建演员`
- `pages/SceneDetailPage.ets:2100` — `新建标签`
- `pages/SceneDetailPage.ets:2109` — `关闭`
- `pages/SceneDetailPage.ets:2116` — `输入名称`
- `pages/SceneDetailPage.ets:2130` — `创建中…`
- `pages/SceneDetailPage.ets:2130` — `创建`
- `pages/SceneDetailPage.ets:2148` — `选择工作室`
- `pages/SceneDetailPage.ets:2148` — `选择演员`
- `pages/SceneDetailPage.ets:2148` — `选择标签`
- `pages/SceneDetailPage.ets:2159` — `关闭`
- `pages/SceneDetailPage.ets:2166` — `搜索名称`
- `pages/SceneDetailPage.ets:2180` — `搜索`
- `pages/SceneDetailPage.ets:2192` — `加载中…`
- `pages/SceneDetailPage.ets:2205` — `选择`
- `pages/SceneDetailPage.ets:2234` — `关闭`
- `pages/SceneDetailPage.ets:2241` — `搜索集合名称`
- `pages/SceneDetailPage.ets:2255` — `搜索`
- `pages/SceneDetailPage.ets:2267` — `加载中…`
- `pages/SceneDetailPage.ets:2271` — `没有匹配的集合`
- `pages/SceneDetailPage.ets:2275` — `（无名称）`
- `pages/SceneDetailPage.ets:2280` — `已选`
- `pages/SceneDetailPage.ets:2289` — `选择`
- `pages/SceneDetailPage.ets:2308` — `合并到另一条短片`
- `pages/SceneDetailPage.ets:2310` — `当前这条会并入你选中的目标，播放记录与 O 计数一起带过去`
- `pages/SceneDetailPage.ets:2314` — `搜索标题 / 编号`
- `pages/SceneDetailPage.ets:2328` — `搜索`
- `pages/SceneDetailPage.ets:2340` — `加载中…`
- `pages/SceneDetailPage.ets:2344` — `没有可选短片`
- `pages/SceneDetailPage.ets:2352` — `（无标题）`
- `pages/SceneDetailPage.ets:2363` — `选它`
- `pages/SceneDetailPage.ets:2378` — `取消`
- `pages/SceneDetailPage.ets:2395` — `BOX 刮削`
- `pages/SceneDetailPage.ets:2397` — `选择 BOX 源后点「开始刮削」，或选「智能」自动尝试所有源；从候选中挑一条手动写回。标题、简介、日期、URL 只补空缺，已有内容不覆盖。`
- `pages/SceneDetailPage.ets:2403` — `允许新建工作室 / 演员 / 标签`
- `pages/SceneDetailPage.ets:2426` — `智能`
- `pages/SceneDetailPage.ets:2470` — `正在刮削…`
- `pages/SceneDetailPage.ets:2470` — `智能刮削`
- `pages/SceneDetailPage.ets:2470` — `开始刮削`
- `pages/SceneDetailPage.ets:2479` — `提交到 BOX（需选定具体源）`
- `pages/SceneDetailPage.ets:2489` — `提交中…`
- `pages/SceneDetailPage.ets:2489` — `提交草稿`
- `pages/SceneDetailPage.ets:2502` — `提交指纹`
- `pages/SceneDetailPage.ets:2532` — `复制链接`
- `pages/SceneDetailPage.ets:2556` — `重试`
- `pages/SceneDetailPage.ets:2579` — `取消`
- `pages/SceneDetailPage.ets:2655` — `选择要写回的字段（只补空缺，不覆盖已有内容）`
- `pages/SceneDetailPage.ets:2657` — `标题`
- `pages/SceneDetailPage.ets:2658` — `详情`
- `pages/SceneDetailPage.ets:2659` — `日期`
- `pages/SceneDetailPage.ets:2661` — `工作室`
- `pages/SceneDetailPage.ets:2662` — `演员`
- `pages/SceneDetailPage.ets:2663` — `标签`
- `pages/SceneDetailPage.ets:2674` — `写回中…`
- `pages/SceneDetailPage.ets:2674` — `写回`
- `pages/SceneDetailPage.ets:2687` — `都不是，跳过`
- `pages/SceneDetailPage.ets:2789` — `没有可用浏览器，网址已复制`
- `pages/SceneDetailPage.ets:2799` — `没有可复制的内容`
- `pages/SceneDetailPage.ets:2947` — `下拉刷新详情`
- `pages/SceneDetailPage.ets:2952` — `（无标题）`
- `pages/SceneDetailPage.ets:2960` — `刮削中…`
- `pages/SceneDetailPage.ets:2966` — `编辑中`
- `pages/SceneDetailPage.ets:2966` — `编辑`
- `pages/SceneDetailPage.ets:2973` — `合并中`
- `pages/SceneDetailPage.ets:2973` — `合并`
- `pages/SceneDetailPage.ets:2980` — `删除`
- `pages/SceneDetailPage.ets:3002` — `基本情報`
- `pages/SceneDetailPage.ets:3003` — `日期`
- `pages/SceneDetailPage.ets:3005` — `番号`
- `pages/SceneDetailPage.ets:3008` — `导演`
- `pages/SceneDetailPage.ets:3010` — `字幕`
- `pages/SceneDetailPage.ets:3011` — `O 计数`
- `pages/SceneDetailPage.ets:3012` — `已看次数`
- `pages/SceneDetailPage.ets:3013` — `分辨率`
- `pages/SceneDetailPage.ets:3014` — `时长`
- `pages/SceneDetailPage.ets:3015` — `整理`
- `pages/SceneDetailPage.ets:3015` — `已整理`
- `pages/SceneDetailPage.ets:3015` — `未整理`
- `pages/SceneDetailPage.ets:3016` — `创建时间`
- `pages/SceneDetailPage.ets:3017` — `修改时间`
- `pages/SceneDetailPage.ets:3019` — `评分`
- `pages/SceneDetailPage.ets:3034` — `清除刮削`
- `pages/SceneDetailPage.ets:3038` — `已整理`
- `pages/SceneDetailPage.ets:3038` — `整理`
- `pages/SceneDetailPage.ets:3042` — `封面`
- `pages/SceneDetailPage.ets:3056` — `工作室`
- `pages/SceneDetailPage.ets:3058` — `未知工作室`
- `pages/SceneDetailPage.ets:3113` — ` · 拍摄时年龄`
- `pages/SceneDetailPage.ets:3115` — `没有演员信息`
- `pages/SceneDetailPage.ets:3204` — `该条目合并了多个文件`
- `pages/SceneDetailPage.ets:3211` — `主`
- `pages/SceneDetailPage.ets:3225` — `设为主文件`
- `pages/SceneDetailPage.ets:3229` — `复制`
- `pages/SceneDetailPage.ets:3277` — `文件夹`
- `pages/SceneDetailPage.ets:3287` — `复制`
- `pages/SceneDetailPage.ets:3299` — `路径`
- `pages/SceneDetailPage.ets:3300` — `大小`
- `pages/SceneDetailPage.ets:3301` — `时长`
- `pages/SceneDetailPage.ets:3302` — `修改时间`
- `pages/SceneDetailPage.ets:3304` — `编码`
- `pages/SceneDetailPage.ets:3314` — `文件名`
- `pages/SceneDetailPage.ets:3321` — `复制`
- `pages/SceneDetailPage.ets:3326` — `文件夹`
- `pages/SceneDetailPage.ets:3333` — `复制`

### `pages/PerformerDetailPage.ets`（113 处）

- `pages/PerformerDetailPage.ets:145` — `缺少演员参数，已返回`
- `pages/PerformerDetailPage.ets:276` — `搜索短片名`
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
- `pages/PerformerDetailPage.ets:618` — `保留项不能同时作为并入项`
- `pages/PerformerDetailPage.ets:659` — `请先选择要保留的演员`
- `pages/PerformerDetailPage.ets:663` — `请至少选择 1 个要并入的演员`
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
- `pages/PerformerDetailPage.ets:1253` — `搜索演员姓名`
- `pages/PerformerDetailPage.ets:1267` — `搜索`
- `pages/PerformerDetailPage.ets:1279` — `加载中…`
- `pages/PerformerDetailPage.ets:1284` — `没有可选演员`
- `pages/PerformerDetailPage.ets:1287` — `没有其他演员可选`
- `pages/PerformerDetailPage.ets:1306` — `当前演员 · `
- `pages/PerformerDetailPage.ets:1319` — `保留它`
- `pages/PerformerDetailPage.ets:1343` — `重选`
- `pages/PerformerDetailPage.ets:1396` — `上一步`
- `pages/PerformerDetailPage.ets:1411` — `下一步`
- `pages/PerformerDetailPage.ets:1426` — `确认合并`
- `pages/PerformerDetailPage.ets:1437` — `并入的演员会被删除，其短片 / 图片 / 标签会转到保留项。此操作不可撤销。`
- `pages/PerformerDetailPage.ets:1454` — `返回修改`
- `pages/PerformerDetailPage.ets:1469` — `合并中…`
- `pages/PerformerDetailPage.ets:1469` — `确认合并`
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
- `pages/PerformerDetailPage.ets:1580` — `图片`
- `pages/PerformerDetailPage.ets:1581` — `画廊`
- `pages/PerformerDetailPage.ets:1582` — `集合`
- `pages/PerformerDetailPage.ets:1583` — `射精`
- `pages/PerformerDetailPage.ets:1584` — `评分`
- `pages/PerformerDetailPage.ets:1603` — `没有链接`
- `pages/PerformerDetailPage.ets:1640` — `短片`
- `pages/PerformerDetailPage.ets:1641` — `图片`
- `pages/PerformerDetailPage.ets:1642` — `画廊`
- `pages/PerformerDetailPage.ets:1643` — `集合`
- `pages/PerformerDetailPage.ets:1644` — `射精`
- `pages/PerformerDetailPage.ets:1690` — `（无名）`
- `pages/PerformerDetailPage.ets:1799` — `女`
- `pages/PerformerDetailPage.ets:1802` — `男`
- `pages/PerformerDetailPage.ets:1805` — `跨性别女`
- `pages/PerformerDetailPage.ets:1808` — `跨性别男`
- `pages/PerformerDetailPage.ets:1810` — `其他`
- `pages/PerformerDetailPage.ets:1827` — `评分`
- `pages/PerformerDetailPage.ets:1879` — `字幕`
- `pages/PerformerDetailPage.ets:1890` — `（无标题）`
- `pages/PerformerDetailPage.ets:2023` — `编辑中`
- `pages/PerformerDetailPage.ets:2023` — `编辑资料`
- `pages/PerformerDetailPage.ets:2030` — `合并中`
- `pages/PerformerDetailPage.ets:2030` — `合并`
- `pages/PerformerDetailPage.ets:2058` — `简介`
- `pages/PerformerDetailPage.ets:2081` — `标签`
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

### `pages/PerformerScrapePage.ets`（69 处）

- `pages/PerformerScrapePage.ets:330` — `未命名`
- `pages/PerformerScrapePage.ets:343` — `服务端没有支持「按名称刮削」的演员刮削器：先去「设置 → 刮削器安装」装一个社区包（Community），再回来重试。`
- `pages/PerformerScrapePage.ets:361` — `这个刮削器不支持按名称搜索：把演员网页链接贴到「URL」模式再试。`
- `pages/PerformerScrapePage.ets:364` — `源站拒绝访问（403 反爬）。换一个刮削器试试。`
- `pages/PerformerScrapePage.ets:367` — `源站没找到该演员（404）。换个刮削器或改用「URL」模式。`
- `pages/PerformerScrapePage.ets:369` — `超时`
- `pages/PerformerScrapePage.ets:370` — `刮削超时：站点响应太慢，换一个刮削器或稍后重试。`
- `pages/PerformerScrapePage.ets:373` — `刮削器返回了空结果，换一个刮削器试试。`
- `pages/PerformerScrapePage.ets:446` — `智能选择未找到结果：请检查演员信息或手动选源`
- `pages/PerformerScrapePage.ets:460` — `请输入演员网页 URL`
- `pages/PerformerScrapePage.ets:460` — `请输入演员名称`
- `pages/PerformerScrapePage.ets:465` — `服务端没有可用的演员刮削器：先去「设置 → 刮削器安装」装一个社区包，或改用「URL」模式。`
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
- `pages/PerformerScrapePage.ets:886` — `从演员详情页进入可写回`
- `pages/PerformerScrapePage.ets:898` — `按名称`
- `pages/PerformerScrapePage.ets:899` — `按 URL`
- `pages/PerformerScrapePage.ets:910` — `识别源`
- `pages/PerformerScrapePage.ets:922` — `智能`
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
- `pages/PerformerScrapePage.ets:1174` — `(无名字)`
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

### `pages/ScrapePage.ets`（65 处）

- `pages/ScrapePage.ets:167` — `未命名`
- `pages/ScrapePage.ets:301` — `这个刮削器只能按 URL 刮，不支持按名称搜：复制作品网页链接，切到「URL」模式再试。`
- `pages/ScrapePage.ets:304` — `源站拒绝访问（403 反爬）。换一个刮削器试试；或让 Stash 走 FlareSolverr 再刮。`
- `pages/ScrapePage.ets:307` — `请求被网关 / 代理拒绝（400）。检查 Stash 容器的代理是否可用后再试。`
- `pages/ScrapePage.ets:309` — `超时`
- `pages/ScrapePage.ets:310` — `刮削超时：站点响应太慢，换一个刮削器或稍后重试。`
- `pages/ScrapePage.ets:312` — `网络错误`
- `pages/ScrapePage.ets:316` — `刮削器返回了空结果，换一个刮削器试试。`
- `pages/ScrapePage.ets:341` — `读取短片失败`
- `pages/ScrapePage.ets:350` — `已读取标题`
- `pages/ScrapePage.ets:356` — `该短片没有文件路径`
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
- `pages/ScrapePage.ets:557` — `无法读取短片当前元数据，已放弃写回（避免覆盖已有数据），请重试`
- `pages/ScrapePage.ets:577` — `　封面已写入`
- `pages/ScrapePage.ets:580` — `　封面改用直链，由服务端下载`
- `pages/ScrapePage.ets:585` — `标题`
- `pages/ScrapePage.ets:588` — `简介`
- `pages/ScrapePage.ets:591` — `日期`
- `pages/ScrapePage.ets:594` — `番号`
- `pages/ScrapePage.ets:597` — `导演`
- `pages/ScrapePage.ets:605` — `基础字段写回失败（服务端未返回 id）`
- `pages/ScrapePage.ets:681` — `　写入工作室`
- `pages/ScrapePage.ets:683` — `　保留原有工作室`
- `pages/ScrapePage.ets:685` — `写回成功`
- `pages/ScrapePage.ets:685` — `关联字段写回失败（服务端未返回 id）`
- `pages/ScrapePage.ets:735` — `写回目标已就绪`
- `pages/ScrapePage.ets:735` — `从详情页进入可写回`
- `pages/ScrapePage.ets:747` — `短片标题`
- `pages/ScrapePage.ets:748` — `名称`
- `pages/ScrapePage.ets:766` — `刮削器`
- `pages/ScrapePage.ets:782` — `安装`
- `pages/ScrapePage.ets:815` — `已选`
- `pages/ScrapePage.ets:839` — `可刮站点：点标签自动填入链接前缀，再补上作品 ID`
- `pages/ScrapePage.ets:858` — `已填入前缀，补上作品 ID 后点「开始刮削」`
- `pages/ScrapePage.ets:886` — `读取短片标题`
- `pages/ScrapePage.ets:899` — `已关联短片，自动读取标题`
- `pages/ScrapePage.ets:899` — `未关联短片，可手动输入`
- `pages/ScrapePage.ets:910` — `重新读取标题`
- `pages/ScrapePage.ets:919` — `输入片名进行刮削`
- `pages/ScrapePage.ets:932` — `输入网页 URL`
- `pages/ScrapePage.ets:962` — `切到「URL」模式`
- `pages/ScrapePage.ets:977` — `刮削结果`
- `pages/ScrapePage.ets:992` — `刮削器未提供封面`
- `pages/ScrapePage.ets:1005` — `(无标题)`
- `pages/ScrapePage.ets:1022` — `工作室`
- `pages/ScrapePage.ets:1046` — `标签`
- `pages/ScrapePage.ets:1073` — `演员`
- `pages/ScrapePage.ets:1114` — `写回中…`
- `pages/ScrapePage.ets:1114` — `写回该短片`
- `pages/ScrapePage.ets:1140` — `处理中…`
- `pages/ScrapePage.ets:1140` — `重新刮削`
- `pages/ScrapePage.ets:1153` — `返回`
- `pages/ScrapePage.ets:1168` — `处理中…`
- `pages/ScrapePage.ets:1168` — `开始刮削`

### `pages/SceneListPage.ets`（58 处）

- `pages/SceneListPage.ets:342` — `已刷新`
- `pages/SceneListPage.ets:437` — `未知工作室`
- `pages/SceneListPage.ets:511` — `字幕`
- `pages/SceneListPage.ets:536` — `（无标题）`
- `pages/SceneListPage.ets:617` — `批量加标签`
- `pages/SceneListPage.ets:620` — `批量加演员`
- `pages/SceneListPage.ets:623` — `批量设工作室`
- `pages/SceneListPage.ets:626` — `批量加集合`
- `pages/SceneListPage.ets:757` — `（主文件已改为刮削过的那条）`
- `pages/SceneListPage.ets:768` — `批量加标签`
- `pages/SceneListPage.ets:778` — `加标签`
- `pages/SceneListPage.ets:788` — `批量加演员`
- `pages/SceneListPage.ets:798` — `加演员`
- `pages/SceneListPage.ets:809` — `批量设工作室`
- `pages/SceneListPage.ets:813` — `设工作室`
- `pages/SceneListPage.ets:842` — `批量加集合`
- `pages/SceneListPage.ets:853` — `加集合`
- `pages/SceneListPage.ets:1020` — `已收藏`
- `pages/SceneListPage.ets:1020` — `收藏`
- `pages/SceneListPage.ets:1051` — `收藏 `
- `pages/SceneListPage.ets:1051` — `取消收藏 `
- `pages/SceneListPage.ets:1052` — `（已自动创建 FAVORITE 标签）`
- `pages/SceneListPage.ets:1053` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1076` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1102` — `已标记整理：`
- `pages/SceneListPage.ets:1102` — `已取消整理：`
- `pages/SceneListPage.ets:1103` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1134` — `删除文件`
- `pages/SceneListPage.ets:1150` — `（含磁盘文件）`
- `pages/SceneListPage.ets:1150` — `（文件保留）`
- `pages/SceneListPage.ets:1151` — `操作失败：服务端没有返回结果`
- `pages/SceneListPage.ets:1176` — `服务端没有返回导出文件`
- `pages/SceneListPage.ets:1237` — `搜索标题 / 演员 / 标签 / 工作室`
- `pages/SceneListPage.ets:1320` — `筛选`
- `pages/SceneListPage.ets:1339` — `多选`
- `pages/SceneListPage.ets:1362` — `清除`
- `pages/SceneListPage.ets:1406` — `下拉刷新列表`
- `pages/SceneListPage.ets:1418` — `加载中…`
- `pages/SceneListPage.ets:1483` — `评分`
- `pages/SceneListPage.ets:1486` — `整理`
- `pages/SceneListPage.ets:1489` — `标签`
- `pages/SceneListPage.ets:1492` — `演员`
- `pages/SceneListPage.ets:1495` — `工作室`
- `pages/SceneListPage.ets:1498` — `集合`
- `pages/SceneListPage.ets:1501` — `合并`
- `pages/SceneListPage.ets:1504` — `导出`
- `pages/SceneListPage.ets:1507` — `删除`
- `pages/SceneListPage.ets:1575` — `删除所选短片`
- `pages/SceneListPage.ets:1589` — `同时删除磁盘文件`
- `pages/SceneListPage.ets:1590` — `默认只删库内记录，文件留在磁盘上`
- `pages/SceneListPage.ets:1610` — `文件将被永久删除，无法恢复。请输入「删除文件」确认：`
- `pages/SceneListPage.ets:1616` — `删除文件`
- `pages/SceneListPage.ets:1640` — `取消`
- `pages/SceneListPage.ets:1653` — `删除（含文件）`
- `pages/SceneListPage.ets:1653` — `删除`
- `pages/SceneListPage.ets:1757` — `搜索`
- `pages/SceneListPage.ets:1778` — `加载中…`
- `pages/SceneListPage.ets:1823` — `取消`

### `pages/TagDetailPage.ets`（58 处）

- `pages/TagDetailPage.ets:282` — `名称不能为空`
- `pages/TagDetailPage.ets:460` — `不能把「保留的标签」自己并进去`
- `pages/TagDetailPage.ets:489` — `请先选择要保留的标签`
- `pages/TagDetailPage.ets:493` — `请至少选择 1 个要并入的标签`
- `pages/TagDetailPage.ets:504` — `请先选择要保留的标签，并至少选 1 个要并入的标签`
- `pages/TagDetailPage.ets:513` — `已合并`
- `pages/TagDetailPage.ets:562` — `标签`
- `pages/TagDetailPage.ets:573` — `简介`
- `pages/TagDetailPage.ets:574` — `别名`
- `pages/TagDetailPage.ets:576` — `父标签`
- `pages/TagDetailPage.ets:602` — `子标签`
- `pages/TagDetailPage.ets:633` — `编辑标签`
- `pages/TagDetailPage.ets:635` — `保存中…`
- `pages/TagDetailPage.ets:640` — `名称 *`
- `pages/TagDetailPage.ets:641` — `标签名称`
- `pages/TagDetailPage.ets:650` — `排序名（sort_name）`
- `pages/TagDetailPage.ets:651` — `如：AAA 前缀`
- `pages/TagDetailPage.ets:660` — `留空保存会清空该字段`
- `pages/TagDetailPage.ets:664` — `简介`
- `pages/TagDetailPage.ets:665` — `简介 / 备注`
- `pages/TagDetailPage.ets:674` — `别名（换行分隔，每行一个）`
- `pages/TagDetailPage.ets:675` — `每行一个别名`
- `pages/TagDetailPage.ets:685` — `收藏`
- `pages/TagDetailPage.ets:727` — `收起候选`
- `pages/TagDetailPage.ets:727` — `选择父标签`
- `pages/TagDetailPage.ets:751` — `取消`
- `pages/TagDetailPage.ets:766` — `保存中…`
- `pages/TagDetailPage.ets:766` — `保存`
- `pages/TagDetailPage.ets:797` — `关闭`
- `pages/TagDetailPage.ets:804` — `搜索标签名`
- `pages/TagDetailPage.ets:821` — `搜索`
- `pages/TagDetailPage.ets:833` — `加载中…`
- `pages/TagDetailPage.ets:837` — `没有可选标签`
- `pages/TagDetailPage.ets:870` — `合并标签`
- `pages/TagDetailPage.ets:879` — `取消`
- `pages/TagDetailPage.ets:886` — `第 1 步 / 3：选择要「保留」的标签（合并后的记录挂在它下面）`
- `pages/TagDetailPage.ets:888` — `第 2 步 / 3：勾选要「并入」的标签（可多选），它们会被删除`
- `pages/TagDetailPage.ets:889` — `第 3 步 / 3：确认合并`
- `pages/TagDetailPage.ets:895` — `搜索标签名`
- `pages/TagDetailPage.ets:912` — `搜索`
- `pages/TagDetailPage.ets:924` — `加载中…`
- `pages/TagDetailPage.ets:929` — `没有可选标签`
- `pages/TagDetailPage.ets:932` — `没有其他可选的标签`
- `pages/TagDetailPage.ets:950` — `保留它`
- `pages/TagDetailPage.ets:976` — `重选`
- `pages/TagDetailPage.ets:1027` — `上一步`
- `pages/TagDetailPage.ets:1042` — `下一步`
- `pages/TagDetailPage.ets:1057` — `确认合并`
- `pages/TagDetailPage.ets:1068` — `并入的标签会被删除，其短片关联会转到保留的标签。此操作不可撤销。`
- `pages/TagDetailPage.ets:1085` — `返回修改`
- `pages/TagDetailPage.ets:1100` — `合并中…`
- `pages/TagDetailPage.ets:1100` — `确认合并`
- `pages/TagDetailPage.ets:1128` — `（无标题）`
- `pages/TagDetailPage.ets:1159` — `编辑中`
- `pages/TagDetailPage.ets:1159` — `编辑`
- `pages/TagDetailPage.ets:1168` — `合并中`
- `pages/TagDetailPage.ets:1168` — `合并`
- `pages/TagDetailPage.ets:1193` — `短片`

### `pages/StudioDetailPage.ets`（51 处）

- `pages/StudioDetailPage.ets:85` — `缺少工作室参数，已返回`
- `pages/StudioDetailPage.ets:223` — `搜索作品名`
- `pages/StudioDetailPage.ets:368` — `工作室名称不能为空`
- `pages/StudioDetailPage.ets:386` — `已保存`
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
- `pages/StudioDetailPage.ets:821` — `统计`
- `pages/StudioDetailPage.ets:825` — `别名`
- `pages/StudioDetailPage.ets:826` — `已整理`
- `pages/StudioDetailPage.ets:826` — `是`
- `pages/StudioDetailPage.ets:826` — `否`
- `pages/StudioDetailPage.ets:827` — `评分`
- `pages/StudioDetailPage.ets:829` — `短片`
- `pages/StudioDetailPage.ets:830` — `图片`
- `pages/StudioDetailPage.ets:831` — `画廊`
- `pages/StudioDetailPage.ets:832` — `演员`
- `pages/StudioDetailPage.ets:833` — `集合`
- `pages/StudioDetailPage.ets:834` — `射精`
- `pages/StudioDetailPage.ets:851` — `层级`
- `pages/StudioDetailPage.ets:855` — `父工作室`
- `pages/StudioDetailPage.ets:856` — `子工作室`
- `pages/StudioDetailPage.ets:873` — `没有链接`
- `pages/StudioDetailPage.ets:930` — `（无标题）`
- `pages/StudioDetailPage.ets:979` — `编辑中`
- `pages/StudioDetailPage.ets:979` — `编辑`
- `pages/StudioDetailPage.ets:1030` — `加载中…`

### `pages/ScanPage.ets`（47 处）

- `pages/ScanPage.ets:57` — `全量重扫`
- `pages/ScanPage.ets:57` — `扫描媒体库`
- `pages/ScanPage.ets:59` — `会重新读取所有文件并重建元数据，耗时较长。确定继续？`
- `pages/ScanPage.ets:60` — `只扫描新增或变更的文件，速度较快。确定继续？`
- `pages/ScanPage.ets:61` — `取消`
- `pages/ScanPage.ets:63` — `开始`
- `pages/ScanPage.ets:144` — `请先选择文件夹`
- `pages/ScanPage.ets:149` — `选择性扫描`
- `pages/ScanPage.ets:151` — `取消`
- `pages/ScanPage.ets:153` — `开始`
- `pages/ScanPage.ets:196` — `\n范围：整个媒体库`
- `pages/ScanPage.ets:198` — `预演清理`
- `pages/ScanPage.ets:198` — `清理缺失文件`
- `pages/ScanPage.ets:200` — `只统计会被清理的条目，不会真的删除。`
- `pages/ScanPage.ets:201` — `会移除库中已不存在的文件记录，不会动磁盘上的文件。`
- `pages/ScanPage.ets:202` — `取消`
- `pages/ScanPage.ets:204` — `开始预演`
- `pages/ScanPage.ets:204` — `开始清理`
- `pages/ScanPage.ets:274` — `选择扫描文件夹（可多选）`
- `pages/ScanPage.ets:284` — `关闭`
- `pages/ScanPage.ets:290` — `搜索文件夹`
- `pages/ScanPage.ets:317` — `全选`
- `pages/ScanPage.ets:326` — `清空`
- `pages/ScanPage.ets:343` — `读取中…`
- `pages/ScanPage.ets:380` — `提交中…`
- `pages/ScanPage.ets:380` — `扫描选中文件夹`
- `pages/ScanPage.ets:418` — `正在提交…`
- `pages/ScanPage.ets:418` — `媒体库扫描`
- `pages/ScanPage.ets:425` — `扫描媒体库`
- `pages/ScanPage.ets:426` — `只处理新增或变更的文件，速度较快`
- `pages/ScanPage.ets:431` — `全量重扫`
- `pages/ScanPage.ets:432` — `重新读取全部文件并重建元数据，耗时较长`
- `pages/ScanPage.ets:440` — `扫描指定文件夹`
- `pages/ScanPage.ets:444` — `未选择文件夹`
- `pages/ScanPage.ets:454` — `选择文件夹`
- `pages/ScanPage.ets:501` — `重新选择`
- `pages/ScanPage.ets:510` — `提交中…`
- `pages/ScanPage.ets:510` — `扫描选中文件夹`
- `pages/ScanPage.ets:532` — `清理缺失文件`
- `pages/ScanPage.ets:534` — `移除库中已不存在的文件记录。磁盘上的文件不会被删除。`
- `pages/ScanPage.ets:542` — `只清理已选文件夹（未选择则整库）`
- `pages/ScanPage.ets:565` — `提交中…`
- `pages/ScanPage.ets:565` — `预演`
- `pages/ScanPage.ets:582` — `提交中…`
- `pages/ScanPage.ets:582` — `清理`
- `pages/ScanPage.ets:614` — `查看任务队列进度`
- `pages/ScanPage.ets:636` — `扫描在 Stash 服务端后台执行，提交后可以离开此页；进度请到「任务队列」查看。`

### `pages/GroupDetailPage.ets`（45 处）

- `pages/GroupDetailPage.ets:201` — `集合`
- `pages/GroupDetailPage.ets:401` — `名称不能为空`
- `pages/GroupDetailPage.ets:407` — `时长请填数字（单位：秒）`
- `pages/GroupDetailPage.ets:412` — `评分请填 0–100 的数字`
- `pages/GroupDetailPage.ets:461` — `删除集合`
- `pages/GroupDetailPage.ets:464` — `取消`
- `pages/GroupDetailPage.ets:469` — `删除`
- `pages/GroupDetailPage.ets:485` — `已删除集合`
- `pages/GroupDetailPage.ets:627` — `评分`
- `pages/GroupDetailPage.ets:639` — `工作室`
- `pages/GroupDetailPage.ets:663` — `标签`
- `pages/GroupDetailPage.ets:693` — `别名`
- `pages/GroupDetailPage.ets:711` — `链接`
- `pages/GroupDetailPage.ets:733` — `编辑`
- `pages/GroupDetailPage.ets:737` — `删除`
- `pages/GroupDetailPage.ets:752` — `编辑集合`
- `pages/GroupDetailPage.ets:755` — `名称`
- `pages/GroupDetailPage.ets:756` — `名称`
- `pages/GroupDetailPage.ets:765` — `别名（单个字符串，用逗号分隔）`
- `pages/GroupDetailPage.ets:766` — `如 别名A, 别名B`
- `pages/GroupDetailPage.ets:777` — `日期`
- `pages/GroupDetailPage.ets:790` — `时长（秒）`
- `pages/GroupDetailPage.ets:791` — `如 5400`
- `pages/GroupDetailPage.ets:807` — `评分（0–100）`
- `pages/GroupDetailPage.ets:821` — `导演`
- `pages/GroupDetailPage.ets:822` — `导演`
- `pages/GroupDetailPage.ets:835` — `简介`
- `pages/GroupDetailPage.ets:836` — `简介 / 剧情概要`
- `pages/GroupDetailPage.ets:846` — `工作室`
- `pages/GroupDetailPage.ets:874` — `选择`
- `pages/GroupDetailPage.ets:911` — `选择`
- `pages/GroupDetailPage.ets:921` — `URL（每行一个）`
- `pages/GroupDetailPage.ets:944` — `取消`
- `pages/GroupDetailPage.ets:959` — `保存中…`
- `pages/GroupDetailPage.ets:959` — `保存`
- `pages/GroupDetailPage.ets:979` — `选择工作室`
- `pages/GroupDetailPage.ets:979` — `选择标签`
- `pages/GroupDetailPage.ets:990` — `关闭`
- `pages/GroupDetailPage.ets:997` — `搜索名称`
- `pages/GroupDetailPage.ets:1014` — `搜索`
- `pages/GroupDetailPage.ets:1026` — `加载中…`
- `pages/GroupDetailPage.ets:1046` — `选择`
- `pages/GroupDetailPage.ets:1074` — `（无标题）`
- `pages/GroupDetailPage.ets:1107` — `短片`
- `pages/GroupDetailPage.ets:1117` — `这个集合还没有短片`

### `pages/FantiaPage.ets`（44 处）

- `pages/FantiaPage.ets:112` — `请填 Fantia 作品 ID（纯数字），也可以直接粘贴作品链接`
- `pages/FantiaPage.ets:119` — `刮削中…`
- `pages/FantiaPage.ets:126` — `投稿 posts`
- `pages/FantiaPage.ets:126` — `商品 products`
- `pages/FantiaPage.ets:167` — `刮削成功`
- `pages/FantiaPage.ets:186` — `先填作品 ID，再下拉刷新`
- `pages/FantiaPage.ets:198` — `作品不存在（404）：ID 或类型选错了，检查后再试。`
- `pages/FantiaPage.ets:201` — `Fantia 拒绝了请求（403 反爬）：检查 Stash 侧的 Cookie / CookieCloud 是否还有效。`
- `pages/FantiaPage.ets:204` — `请求被网关 / 代理拒绝（400）：先确认 Stash 容器能正常访问 fantia.jp。`
- `pages/FantiaPage.ets:206` — `超时`
- `pages/FantiaPage.ets:207` — `刮削超时：Fantia 响应慢，稍后重试。`
- `pages/FantiaPage.ets:216` — `没有关联短片：从短片详情页进入才能写回`
- `pages/FantiaPage.ets:220` — `写回中…`
- `pages/FantiaPage.ets:285` — `无法读取短片当前元数据，已放弃写回（避免覆盖已有数据），请重试`
- `pages/FantiaPage.ets:305` — `　封面已写入`
- `pages/FantiaPage.ets:308` — `　封面改用直链，由服务端下载`
- `pages/FantiaPage.ets:316` — `基础字段写回失败（服务端未返回 id）`
- `pages/FantiaPage.ets:378` — `写回成功`
- `pages/FantiaPage.ets:378` — `关联字段写回失败（服务端未返回 id）`
- `pages/FantiaPage.ets:379` — `标题未变`
- `pages/FantiaPage.ets:379` — `标题已更新`
- `pages/FantiaPage.ets:382` — `　写入工作室`
- `pages/FantiaPage.ets:384` — `　保留原有工作室`
- `pages/FantiaPage.ets:434` — `Fantia 刮削`
- `pages/FantiaPage.ets:435` — `写回目标已就绪`
- `pages/FantiaPage.ets:435` — `从短片详情进入可写回`
- `pages/FantiaPage.ets:440` — `下拉刷新刮削结果`
- `pages/FantiaPage.ets:444` — `投稿 posts`
- `pages/FantiaPage.ets:445` — `商品 products`
- `pages/FantiaPage.ets:453` — `作品 ID`
- `pages/FantiaPage.ets:457` — `只要数字，例如 123456`
- `pages/FantiaPage.ets:473` — `也可以直接粘贴作品链接，会自动取末尾的数字 ID`
- `pages/FantiaPage.ets:497` — `刮削结果`
- `pages/FantiaPage.ets:507` — `(无标题)`
- `pages/FantiaPage.ets:521` — `工作室`
- `pages/FantiaPage.ets:537` — `演员`
- `pages/FantiaPage.ets:552` — `标签`
- `pages/FantiaPage.ets:579` — `写回中…`
- `pages/FantiaPage.ets:579` — `写回该短片`
- `pages/FantiaPage.ets:615` — `处理中…`
- `pages/FantiaPage.ets:615` — `重新刮削`
- `pages/FantiaPage.ets:628` — `返回`
- `pages/FantiaPage.ets:643` — `处理中…`
- `pages/FantiaPage.ets:643` — `开始刮削`

### `pages/IdentifyPage.ets`（43 处）

- `pages/IdentifyPage.ets:394` — `请至少选择一个识别来源`
- `pages/IdentifyPage.ets:398` — `请选择至少一个文件夹，或改为识别全部`
- `pages/IdentifyPage.ets:411` — `已在服务端开始识别`
- `pages/IdentifyPage.ets:412` — `已在服务端开始识别`
- `pages/IdentifyPage.ets:495` — `识别范围`
- `pages/IdentifyPage.ets:496` — `按文件名自动匹配元数据；选择文件夹则只识别该目录内的短片。`
- `pages/IdentifyPage.ets:513` — `全部短片`
- `pages/IdentifyPage.ets:517` — `识别媒体库里的所有短片`
- `pages/IdentifyPage.ets:550` — `指定库文件夹`
- `pages/IdentifyPage.ets:556` — `只识别选中的目录`
- `pages/IdentifyPage.ets:573` — `还没有选择文件夹`
- `pages/IdentifyPage.ets:608` — `选择文件夹`
- `pages/IdentifyPage.ets:636` — `识别来源`
- `pages/IdentifyPage.ets:637` — `按勾选顺序匹配，第一个命中即采用（可多选）。`
- `pages/IdentifyPage.ets:653` — `全选`
- `pages/IdentifyPage.ets:665` — `清空`
- `pages/IdentifyPage.ets:674` — `服务器未配置任何刮削器或 Stash-box，请先在 Stash 网页端配置。`
- `pages/IdentifyPage.ets:681` — `刮削器`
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
- `pages/IdentifyPage.ets:1049` — `批量识别`
- `pages/IdentifyPage.ets:1050` — `按来源顺序自动匹配短片元数据`
- `pages/IdentifyPage.ets:1080` — `重试`

### `pages/SettingsPage.ets`（43 处）

- `pages/SettingsPage.ets:59` — `检测中…`
- `pages/SettingsPage.ets:142` — `测速中…`
- `pages/SettingsPage.ets:145` — `不可达`
- `pages/SettingsPage.ets:181` — `请输入档案名称`
- `pages/SettingsPage.ets:186` — `改名失败：名称已存在`
- `pages/SettingsPage.ets:197` — `删除档案`
- `pages/SettingsPage.ets:199` — `取消`
- `pages/SettingsPage.ets:201` — `删除`
- `pages/SettingsPage.ets:224` — `当前档案没有配置内网地址`
- `pages/SettingsPage.ets:228` — `当前档案没有配置外网地址`
- `pages/SettingsPage.ets:237` — `已恢复自动选择`
- `pages/SettingsPage.ets:237` — `已锁定内网`
- `pages/SettingsPage.ets:237` — `已锁定外网`
- `pages/SettingsPage.ets:245` — `检测中…`
- `pages/SettingsPage.ets:250` — `已就绪`
- `pages/SettingsPage.ets:250` — `未创建`
- `pages/SettingsPage.ets:253` — `检测失败`
- `pages/SettingsPage.ets:268` — `已就绪`
- `pages/SettingsPage.ets:270` — `已创建收藏标签「FAVORITE」`
- `pages/SettingsPage.ets:270` — `收藏标签已存在`
- `pages/SettingsPage.ets:275` — `未创建`
- `pages/SettingsPage.ets:344` — `全量重扫`
- `pages/SettingsPage.ets:344` — `扫描媒体库`
- `pages/SettingsPage.ets:346` — `重新读取所有文件并重建元数据，耗时较长。确定继续？`
- `pages/SettingsPage.ets:347` — `只扫描新增或变更的文件，速度较快。确定继续？`
- `pages/SettingsPage.ets:348` — `取消`
- `pages/SettingsPage.ets:350` — `开始`
- `pages/SettingsPage.ets:363` — `扫描已提交，可在「任务队列」查看进度`
- `pages/SettingsPage.ets:363` — `扫描提交失败`
- `pages/SettingsPage.ets:405` — `打开 GitHub 失败，请检查浏览器是否可用`
- `pages/SettingsPage.ets:593` — `内网`
- `pages/SettingsPage.ets:593` — `外网`
- `pages/SettingsPage.ets:594` — `未配置`
- `pages/SettingsPage.ets:629` — `收藏 = FAVORITE 标签 + favorite_at；新库首次收藏会自动创建`
- `pages/SettingsPage.ets:637` — `检测中…`
- `pages/SettingsPage.ets:681` — `档案名称`
- `pages/SettingsPage.ets:712` — `当前`
- `pages/SettingsPage.ets:721` — `未配置`
- `pages/SettingsPage.ets:726` — `未配置`
- `pages/SettingsPage.ets:764` — `正在测速…`
- `pages/SettingsPage.ets:765` — `延迟为 /graphql 实测（3 秒超时）；点击档案切换并回到首页`
- `pages/SettingsPage.ets:848` — `Stash 媒体库的鸿蒙原生客户端`
- `pages/SettingsPage.ets:853` — `读取中…`

### `pages/DedupePage.ets`（36 处）

- `pages/DedupePage.ets:69` — `正在扫描…`
- `pages/DedupePage.ets:84` — `没有找到重复项（调大指纹距离再试）`
- `pages/DedupePage.ets:165` — `（无标题）`
- `pages/DedupePage.ets:225` — `时长相同`
- `pages/DedupePage.ets:236` — `分辨率不同`
- `pages/DedupePage.ets:238` — `与所选一致`
- `pages/DedupePage.ets:244` — `当前保留`
- `pages/DedupePage.ets:248` — `与所选一致`
- `pages/DedupePage.ets:274` — `删除文件`
- `pages/DedupePage.ets:299` — `删除失败：服务端没有返回结果`
- `pages/DedupePage.ets:306` — `（含磁盘文件）`
- `pages/DedupePage.ets:306` — `（文件保留）`
- `pages/DedupePage.ets:329` — `合并失败：服务端没有返回结果`
- `pages/DedupePage.ets:345` — `指纹距离`
- `pages/DedupePage.ets:347` — `完全一致`
- `pages/DedupePage.ets:368` — `0 = 完全一致；调大后会多出相似但不完全相同的条目`
- `pages/DedupePage.ets:373` — `时长差`
- `pages/DedupePage.ets:375` — `不限`
- `pages/DedupePage.ets:396` — `0 = 不限；组内时长跨度超过阈值就整组隐藏（本地过滤，拖动即时生效）`
- `pages/DedupePage.ets:409` — `处理中…`
- `pages/DedupePage.ets:409` — `开始扫描`
- `pages/DedupePage.ets:445` — `保留`
- `pages/DedupePage.ets:521` — `合并到所选`
- `pages/DedupePage.ets:536` — `删除其余`
- `pages/DedupePage.ets:554` — `删除重复项`
- `pages/DedupePage.ets:564` — `同时删除磁盘文件`
- `pages/DedupePage.ets:565` — `默认只删库内记录，文件留在磁盘上`
- `pages/DedupePage.ets:580` — `文件将被永久删除，无法恢复。请输入「删除文件」确认：`
- `pages/DedupePage.ets:584` — `删除文件`
- `pages/DedupePage.ets:598` — `取消`
- `pages/DedupePage.ets:608` — `删除（含文件）`
- `pages/DedupePage.ets:608` — `删除`
- `pages/DedupePage.ets:665` — `正在扫描…`
- `pages/DedupePage.ets:667` — `当前时长差下没有可显示的组，调大阈值试试`
- `pages/DedupePage.ets:667` — `没有找到重复项`
- `pages/DedupePage.ets:668` — `调好距离后点「开始扫描」`

### `pages/StudioListPage.ets`（27 处）

- `pages/StudioListPage.ets:241` — `请输入工作室名称`
- `pages/StudioListPage.ets:249` — `新建失败`
- `pages/StudioListPage.ets:598` — `取消全选`
- `pages/StudioListPage.ets:598` — `全选`
- `pages/StudioListPage.ets:599` — `编辑`
- `pages/StudioListPage.ets:600` — `导出`
- `pages/StudioListPage.ets:601` — `删除`
- `pages/StudioListPage.ets:602` — `退出多选`
- `pages/StudioListPage.ets:671` — `服务端没有返回导出文件`
- `pages/StudioListPage.ets:796` — `重试`
- `pages/StudioListPage.ets:875` — `还没有工作室`
- `pages/StudioListPage.ets:927` — `搜索工作室名`
- `pages/StudioListPage.ets:983` — `按父子层级展示`
- `pages/StudioListPage.ets:994` — `平铺列表`
- `pages/StudioListPage.ets:994` — `层级树`
- `pages/StudioListPage.ets:1013` — `收起`
- `pages/StudioListPage.ets:1013` — `新建`
- `pages/StudioListPage.ets:1025` — `下拉刷新列表`
- `pages/StudioListPage.ets:1057` — `新建工作室`
- `pages/StudioListPage.ets:1065` — `关闭`
- `pages/StudioListPage.ets:1071` — `输入工作室名称`
- `pages/StudioListPage.ets:1085` — `创建中…`
- `pages/StudioListPage.ets:1085` — `创建`
- `pages/StudioListPage.ets:1128` — `删除后不可撤销，确认继续？`
- `pages/StudioListPage.ets:1133` — `取消`
- `pages/StudioListPage.ets:1143` — `删除中…`
- `pages/StudioListPage.ets:1143` — `删除`

### `pages/TagsPage.ets`（25 处）

- `pages/TagsPage.ets:234` — `请输入标签名称`
- `pages/TagsPage.ets:255` — `新建失败：服务端未返回 id`
- `pages/TagsPage.ets:268` — `新建标签`
- `pages/TagsPage.ets:277` — `关闭`
- `pages/TagsPage.ets:284` — `标签名称`
- `pages/TagsPage.ets:301` — `创建中…`
- `pages/TagsPage.ets:301` — `创建`
- `pages/TagsPage.ets:313` — `名称为空，先输入再创建`
- `pages/TagsPage.ets:427` — `取消全选`
- `pages/TagsPage.ets:427` — `全选`
- `pages/TagsPage.ets:428` — `编辑`
- `pages/TagsPage.ets:429` — `合并`
- `pages/TagsPage.ets:430` — `导出`
- `pages/TagsPage.ets:431` — `删除`
- `pages/TagsPage.ets:432` — `退出多选`
- `pages/TagsPage.ets:503` — `服务端没有返回导出文件`
- `pages/TagsPage.ets:549` — `请选择另一个目标`
- `pages/TagsPage.ets:600` — `搜索标签名`
- `pages/TagsPage.ets:654` — `收起`
- `pages/TagsPage.ets:654` — `新建`
- `pages/TagsPage.ets:675` — `下拉刷新列表`
- `pages/TagsPage.ets:813` — `删除后不可撤销，确认继续？`
- `pages/TagsPage.ets:818` — `取消`
- `pages/TagsPage.ets:828` — `删除中…`
- `pages/TagsPage.ets:828` — `删除`

### `pages/PerformerListPage.ets`（23 处）

- `pages/PerformerListPage.ets:72` — `名字`
- `pages/PerformerListPage.ets:73` — `参演数`
- `pages/PerformerListPage.ets:74` — `最近更新`
- `pages/PerformerListPage.ets:75` — `评分`
- `pages/PerformerListPage.ets:316` — `暂无资料`
- `pages/PerformerListPage.ets:377` — `（无名）`
- `pages/PerformerListPage.ets:418` — `搜索演员名`
- `pages/PerformerListPage.ets:534` — `取消全选`
- `pages/PerformerListPage.ets:534` — `全选`
- `pages/PerformerListPage.ets:535` — `编辑`
- `pages/PerformerListPage.ets:536` — `合并`
- `pages/PerformerListPage.ets:537` — `导出`
- `pages/PerformerListPage.ets:538` — `删除`
- `pages/PerformerListPage.ets:539` — `退出多选`
- `pages/PerformerListPage.ets:614` — `请选择另一个目标`
- `pages/PerformerListPage.ets:655` — `服务端没有返回导出文件`
- `pages/PerformerListPage.ets:677` — `加载中…`
- `pages/PerformerListPage.ets:725` — `下拉刷新列表`
- `pages/PerformerListPage.ets:737` — `加载中…`
- `pages/PerformerListPage.ets:831` — `删除后不可撤销，确认继续？`
- `pages/PerformerListPage.ets:836` — `取消`
- `pages/PerformerListPage.ets:846` — `删除中…`
- `pages/PerformerListPage.ets:846` — `删除`

### `pages/GroupsPage.ets`（22 处）

- `pages/GroupsPage.ets:212` — `请输入集合名称`
- `pages/GroupsPage.ets:244` — `（未命名）`
- `pages/GroupsPage.ets:294` — `新建集合`
- `pages/GroupsPage.ets:297` — `名称`
- `pages/GroupsPage.ets:298` — `集合名称`
- `pages/GroupsPage.ets:320` — `取消`
- `pages/GroupsPage.ets:335` — `创建中…`
- `pages/GroupsPage.ets:335` — `创建`
- `pages/GroupsPage.ets:476` — `取消全选`
- `pages/GroupsPage.ets:476` — `全选`
- `pages/GroupsPage.ets:477` — `编辑`
- `pages/GroupsPage.ets:478` — `导出`
- `pages/GroupsPage.ets:479` — `删除`
- `pages/GroupsPage.ets:480` — `退出多选`
- `pages/GroupsPage.ets:545` — `服务端没有返回导出文件`
- `pages/GroupsPage.ets:593` — `搜索集合名`
- `pages/GroupsPage.ets:646` — `＋ 新建`
- `pages/GroupsPage.ets:663` — `下拉刷新列表`
- `pages/GroupsPage.ets:811` — `删除后不可撤销，确认继续？`
- `pages/GroupsPage.ets:816` — `取消`
- `pages/GroupsPage.ets:826` — `删除中…`
- `pages/GroupsPage.ets:826` — `删除`

### `pages/ServerSettingsPage.ets`（22 处）

- `pages/ServerSettingsPage.ets:97` — `请至少填写一个地址`
- `pages/ServerSettingsPage.ets:101` — `测试中…`
- `pages/ServerSettingsPage.ets:116` — `请至少填写一个地址`
- `pages/ServerSettingsPage.ets:134` — `已保存，后续请求立即使用新配置`
- `pages/ServerSettingsPage.ets:135` — `服务器设置已保存`
- `pages/ServerSettingsPage.ets:165` — `服务器设置`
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

### `pages/FavoritesPage.ets`（18 处）

- `pages/FavoritesPage.ets:67` — `短片`
- `pages/FavoritesPage.ets:67` — `演员`
- `pages/FavoritesPage.ets:67` — `工作室`
- `pages/FavoritesPage.ets:637` — `未知工作室`
- `pages/FavoritesPage.ets:706` — `字幕`
- `pages/FavoritesPage.ets:719` — `（无标题）`
- `pages/FavoritesPage.ets:807` — `（未命名）`
- `pages/FavoritesPage.ets:878` — `（未命名）`
- `pages/FavoritesPage.ets:940` — `最新添加`
- `pages/FavoritesPage.ets:943` — `最早添加`
- `pages/FavoritesPage.ets:946` — `评分最高`
- `pages/FavoritesPage.ets:949` — `标题`
- `pages/FavoritesPage.ets:952` — `时长`
- `pages/FavoritesPage.ets:1062` — `下拉刷新收藏`
- `pages/FavoritesPage.ets:1074` — `加载中…`
- `pages/FavoritesPage.ets:1119` — `在演员详情页点右上角星标即可收藏`
- `pages/FavoritesPage.ets:1140` — `加载中…`
- `pages/FavoritesPage.ets:1210` — `加载中…`

### `pages/HomePage.ets`（15 处）

- `pages/HomePage.ets:80` — `主页`
- `pages/HomePage.ets:80` — `短片`
- `pages/HomePage.ets:80` — `收藏`
- `pages/HomePage.ets:80` — `资料库`
- `pages/HomePage.ets:80` — `设置`
- `pages/HomePage.ets:226` — `未知工作室`
- `pages/HomePage.ets:295` — `（无标题）`
- `pages/HomePage.ets:328` — `已整理`
- `pages/HomePage.ets:331` — `字幕`
- `pages/HomePage.ets:347` — `查看详情`
- `pages/HomePage.ets:419` — `字幕`
- `pages/HomePage.ets:439` — `（无标题）`
- `pages/HomePage.ets:466` — `鸿蒙原生 · 液态玻璃`
- `pages/HomePage.ets:488` — `重试`
- `pages/HomePage.ets:518` — `最近添加`

### `pages/SearchPage.ets`（14 处）

- `pages/SearchPage.ets:159` — `合集`
- `pages/SearchPage.ets:173` — `（无标题）`
- `pages/SearchPage.ets:184` — `短片`
- `pages/SearchPage.ets:322` — `清空`
- `pages/SearchPage.ets:356` — `输入关键词，一次搜遍短片、演员、工作室、标签和合集`
- `pages/SearchPage.ets:373` — `短片 / 演员 / 工作室 / 标签 / 合集`
- `pages/SearchPage.ets:454` — `短片`
- `pages/SearchPage.ets:460` — `演员`
- `pages/SearchPage.ets:462` — `演员`
- `pages/SearchPage.ets:467` — `工作室`
- `pages/SearchPage.ets:469` — `工作室`
- `pages/SearchPage.ets:474` — `标签`
- `pages/SearchPage.ets:476` — `标签`
- `pages/SearchPage.ets:481` — `合集`

### `pages/StatsPage.ets`（14 处）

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
- `pages/StatsPage.ets:146` — `媒体库汇总`

### `pages/DataExportPage.ets`（13 处）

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
- `pages/DataExportPage.ets:140` — `服务端生成导出包，下载到手机保存`
- `pages/DataExportPage.ets:161` — `例如演员关联的标签、工作室等`
- `pages/DataExportPage.ets:204` — `说明：导出由 Stash 服务端生成（exportObjects），客户端只负责下载与保存。图库 / 图片相关导出需要服务端已启用对应内容。`

### `pages/SceneFilterPage.ets`（12 处）

- `pages/SceneFilterPage.ets:661` — `< 10 分钟`
- `pages/SceneFilterPage.ets:665` — `10 - 30 分钟`
- `pages/SceneFilterPage.ets:669` — `30 - 60 分钟`
- `pages/SceneFilterPage.ets:673` — `> 60 分钟`
- `pages/SceneFilterPage.ets:705` — `近 7 天`
- `pages/SceneFilterPage.ets:709` — `近 30 天`
- `pages/SceneFilterPage.ets:713` — `近 1 年`
- `pages/SceneFilterPage.ets:723` — `输入工作室 / 演员 / 标签名称`
- `pages/SceneFilterPage.ets:785` — `加载选项…`
- `pages/SceneFilterPage.ets:799` — `工作室`
- `pages/SceneFilterPage.ets:818` — `演员`
- `pages/SceneFilterPage.ets:837` — `标签`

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

### `api/StashApi.ets`（7 处）

- `api/StashApi.ets:1026` — `创建收藏标签失败：服务端未返回结果`
- `api/StashApi.ets:1030` — `创建收藏标签失败：服务端未返回标签`
- `api/StashApi.ets:1035` — `创建收藏标签失败：没有返回标签 ID`
- `api/StashApi.ets:1467` — `读取待整理计数失败：服务端未返回结果`
- `api/StashApi.ets:1848` — `写入失败`
- `api/StashApi.ets:1868` — `写入失败`
- `api/StashApi.ets:2815` — `请至少选择一个识别来源`

### `pages/Index.ets`（6 处）

- `pages/Index.ets:51` — `超薄材质，透明感最强，适合浮层提示`
- `pages/Index.ets:52` — `薄材质，轻微模糊，适合列表项`
- `pages/Index.ets:53` — `常规玻璃卡片，模糊与透明平衡`
- `pages/Index.ets:54` — `厚重材质，模糊感强，适合主卡片`
- `pages/Index.ets:55` — `最厚材质，近似毛玻璃，适合弹窗背景`
- `pages/Index.ets:70` — `内容区`

### `pages/PluginsPage.ets`（5 处）

- `pages/PluginsPage.ets:135` — `(未命名)`
- `pages/PluginsPage.ets:178` — `运行`
- `pages/PluginsPage.ets:209` — `插件`
- `pages/PluginsPage.ets:215` — `任务`
- `pages/PluginsPage.ets:219` — `这个 Stash 没有可运行的插件任务`

### `pages/ScrapeHubPage.ets`（5 处）

- `pages/ScrapeHubPage.ets:80` — `抓取 / 补充短片元数据`
- `pages/ScrapeHubPage.ets:91` — `按名称或 URL 抓取元数据，可写回指定短片`
- `pages/ScrapeHubPage.ets:94` — `按 Fantia 作品 ID 单独刮削`
- `pages/ScrapeHubPage.ets:96` — `批量识别`
- `pages/ScrapeHubPage.ets:97` — `按刮削器 / Stash-box 顺序自动匹配短片`

### `pages/ReleasesPage.ets`（4 处）

- `pages/ReleasesPage.ets:165` — `复制链接`
- `pages/ReleasesPage.ets:183` — `当前版本`
- `pages/ReleasesPage.ets:232` — `本地缓存`
- `pages/ReleasesPage.ets:250` — `重试`

### `common/BatchQueue.ets`（3 处）

- `common/BatchQueue.ets:104` — `全部完成`
- `common/BatchQueue.ets:120` — `服务器档案已切换，任务中止`
- `common/BatchQueue.ets:134` — `已取消`

### `common/Exporter.ets`（2 处）

- `common/Exporter.ets:52` — `服务器没有返回文件内容`
- `common/Exporter.ets:60` — `已取消保存`

### `pages/DiagnosticsPage.ets`（2 处）

- `pages/DiagnosticsPage.ets:99` — `服务端没有返回版本`
- `pages/DiagnosticsPage.ets:406` — `发起任意 GraphQL 请求后，这里会按 operation 汇总`

### `common/Biometric.ets`（1 处）

- `common/Biometric.ets:29` — `取消`

### `models/SceneFilter.ets`（1 处）

- `models/SceneFilter.ets:166` — `未设置筛选`

### `pages/LibraryPage.ets`（1 处）

- `pages/LibraryPage.ets:120` — `重试`

### `pages/LoginPage.ets`（1 处）

- `pages/LoginPage.ets:170` — `点击 Stash 设置获取`

### `pages/ScraperStorePage.ets`（1 处）

- `pages/ScraperStorePage.ets:241` — `超时`

## 二、拼接行（`+` 拼接的一部分，建议整句模板化；按文件分组，按数量降序）

### `pages/SceneDetailPage.ets`（66 处）

- `pages/SceneDetailPage.ets:172` — `加载失败：`
- `pages/SceneDetailPage.ets:197` — `刷新失败：`
- `pages/SceneDetailPage.ets:218` — `刷新失败：`
- `pages/SceneDetailPage.ets:335` — `音频 `
- `pages/SceneDetailPage.ets:371` — ` 岁`
- `pages/SceneDetailPage.ets:385` — `操作失败：`
- `pages/SceneDetailPage.ets:397` — `操作失败：`
- `pages/SceneDetailPage.ets:410` — `操作失败：`
- `pages/SceneDetailPage.ets:421` — `操作失败：`
- `pages/SceneDetailPage.ets:458` — `删除失败：`
- `pages/SceneDetailPage.ets:466` — `评分失败：`
- `pages/SceneDetailPage.ets:549` — `保存失败：`
- `pages/SceneDetailPage.ets:572` — `字段已保存，集合保存失败：`
- `pages/SceneDetailPage.ets:617` — `加载失败：`
- `pages/SceneDetailPage.ets:718` — `加载集合失败：`
- `pages/SceneDetailPage.ets:760` — `加载列表失败：`
- `pages/SceneDetailPage.ets:782` — `读取 BOX 配置失败：`
- `pages/SceneDetailPage.ets:824` — `草稿已提交到 `
- `pages/SceneDetailPage.ets:829` — `提交草稿失败：`
- `pages/SceneDetailPage.ets:848` — `指纹已提交到 `
- `pages/SceneDetailPage.ets:850` — `提交指纹失败：`
- `pages/SceneDetailPage.ets:952` — `正在智能刮削（自动尝试 `
- `pages/SceneDetailPage.ets:952` — ` 个源）…`
- `pages/SceneDetailPage.ets:973` — `正在用 `
- `pages/SceneDetailPage.ets:973` — ` 刮削…`
- `pages/SceneDetailPage.ets:1008` — `刮削失败：`
- `pages/SceneDetailPage.ets:1016` — ` 个源均失败`
- `pages/SceneDetailPage.ets:1018` — `；`
- `pages/SceneDetailPage.ets:1018` — `：`
- `pages/SceneDetailPage.ets:1313` — `，`
- `pages/SceneDetailPage.ets:1313` — ` 个名字库里没有`
- `pages/SceneDetailPage.ets:1316` — `，`
- `pages/SceneDetailPage.ets:1316` — ` 个查询失败（可重试）`
- `pages/SceneDetailPage.ets:1320` — `有 `
- `pages/SceneDetailPage.ets:1320` — ` 个名字查询失败，可再点一次写回重试`
- `pages/SceneDetailPage.ets:1324` — `写回失败：`
- `pages/SceneDetailPage.ets:1408` — `清除失败：`
- `pages/SceneDetailPage.ets:1433` — `已收藏`
- `pages/SceneDetailPage.ets:1441` — `操作失败：`
- `pages/SceneDetailPage.ets:1456` — `会与「`
- `pages/SceneDetailPage.ets:1457` — `」合并：刮削更完整的那条留作主文件，另一条随后被删除。此操作不可撤销。`
- `pages/SceneDetailPage.ets:1522` — `已合并到：`
- `pages/SceneDetailPage.ets:1534` — `合并失败：`
- `pages/SceneDetailPage.ets:1555` — `设置失败：`
- `pages/SceneDetailPage.ets:1836` — `演员 (`
- `pages/SceneDetailPage.ets:1884` — `标签 (`
- `pages/SceneDetailPage.ets:1932` — `集合 (`
- `pages/SceneDetailPage.ets:2058` — `已新建工作室：`
- `pages/SceneDetailPage.ets:2071` — `已新建演员：`
- `pages/SceneDetailPage.ets:2084` — `已新建标签：`
- `pages/SceneDetailPage.ets:2091` — `新建失败：`
- `pages/SceneDetailPage.ets:2149` — `（`
- `pages/SceneDetailPage.ets:2149` — `）`
- `pages/SceneDetailPage.ets:2224` — `选择集合（`
- `pages/SceneDetailPage.ets:2224` — `）`
- `pages/SceneDetailPage.ets:2631` — `来源：`
- `pages/SceneDetailPage.ets:2792` — `打开链接失败：`
- `pages/SceneDetailPage.ets:2806` — `已复制：`
- `pages/SceneDetailPage.ets:2808` — `复制失败：`
- `pages/SceneDetailPage.ets:2811` — `复制失败：`
- `pages/SceneDetailPage.ets:3085` — `所属集合 (`
- `pages/SceneDetailPage.ets:3113` — `演员 (`
- `pages/SceneDetailPage.ets:3149` — `标签 (`
- `pages/SceneDetailPage.ets:3201` — `文件（`
- `pages/SceneDetailPage.ets:3201` — ` 个）`
- `pages/SceneDetailPage.ets:3254` — `修改时间  `

### `pages/PerformerDetailPage.ets`（36 处）

- `pages/PerformerDetailPage.ets:183` — `加载失败：`
- `pages/PerformerDetailPage.ets:225` — `刷新失败：`
- `pages/PerformerDetailPage.ets:242` — `参演短片 (`
- `pages/PerformerDetailPage.ets:242` — `) · 搜索「`
- `pages/PerformerDetailPage.ets:244` — `参演短片 (`
- `pages/PerformerDetailPage.ets:377` — `没有可用的浏览器：`
- `pages/PerformerDetailPage.ets:380` — `打开链接失败：`
- `pages/PerformerDetailPage.ets:544` — `保存失败：`
- `pages/PerformerDetailPage.ets:572` — `加载列表失败：`
- `pages/PerformerDetailPage.ets:682` — `已合并到：`
- `pages/PerformerDetailPage.ets:686` — `合并失败：`
- `pages/PerformerDetailPage.ets:723` — `享年 `
- `pages/PerformerDetailPage.ets:723` — ` 岁`
- `pages/PerformerDetailPage.ets:734` — ` 岁`
- `pages/PerformerDetailPage.ets:1240` — `提示：当前页的演员（`
- `pages/PerformerDetailPage.ets:1240` — `）也可以作为保留项`
- `pages/PerformerDetailPage.ets:1306` — ` 部`
- `pages/PerformerDetailPage.ets:1334` — `保留：`
- `pages/PerformerDetailPage.ets:1349` — `已选并入 `
- `pages/PerformerDetailPage.ets:1349` — ` 个`
- `pages/PerformerDetailPage.ets:1370` — ` 部`
- `pages/PerformerDetailPage.ets:1429` — `保留：`
- `pages/PerformerDetailPage.ets:1433` — `并入（`
- `pages/PerformerDetailPage.ets:1433` — ` 个）：`
- `pages/PerformerDetailPage.ets:1522` — `别名 (`
- `pages/PerformerDetailPage.ets:1579` — ` 部`
- `pages/PerformerDetailPage.ets:1580` — ` 张`
- `pages/PerformerDetailPage.ets:1581` — ` 个`
- `pages/PerformerDetailPage.ets:1582` — ` 个`
- `pages/PerformerDetailPage.ets:1583` — ` 次`
- `pages/PerformerDetailPage.ets:1598` — `链接 (`
- `pages/PerformerDetailPage.ets:1658` — `逝世 `
- `pages/PerformerDetailPage.ets:1717` — ` 部作品`
- `pages/PerformerDetailPage.ets:1980` — ` 部作品`
- `pages/PerformerDetailPage.ets:2118` — `没有匹配「`
- `pages/PerformerDetailPage.ets:2118` — `」的作品`

### `pages/SceneListPage.ets`（36 处）

- `pages/SceneListPage.ets:676` — `加载候选失败：`
- `pages/SceneListPage.ets:752` — `合并 `
- `pages/SceneListPage.ets:752` — ` 条`
- `pages/SceneListPage.ets:756` — `已提交合并任务：`
- `pages/SceneListPage.ets:756` — ` 条`
- `pages/SceneListPage.ets:820` — `读取集合失败：`
- `pages/SceneListPage.ets:863` — `所选条目都已`
- `pages/SceneListPage.ets:863` — `，无需处理`
- `pages/SceneListPage.ets:865` — `已提交后台任务：`
- `pages/SceneListPage.ets:865` — ` 条`
- `pages/SceneListPage.ets:866` — `（跳过 `
- `pages/SceneListPage.ets:866` — ` 条重复）`
- `pages/SceneListPage.ets:1051` — `已`
- `pages/SceneListPage.ets:1051` — ` 条`
- `pages/SceneListPage.ets:1055` — `操作失败：`
- `pages/SceneListPage.ets:1075` — `已设置评分：`
- `pages/SceneListPage.ets:1075` — ` 条`
- `pages/SceneListPage.ets:1078` — `设置评分失败：`
- `pages/SceneListPage.ets:1102` — ` 条`
- `pages/SceneListPage.ets:1105` — `修改整理状态失败：`
- `pages/SceneListPage.ets:1150` — `已删除 `
- `pages/SceneListPage.ets:1150` — ` 条`
- `pages/SceneListPage.ets:1153` — `删除失败：`
- `pages/SceneListPage.ets:1182` — `已保存到：`
- `pages/SceneListPage.ets:1182` — `保存失败：`
- `pages/SceneListPage.ets:1184` — `导出失败：`
- `pages/SceneListPage.ets:1196` — `共 `
- `pages/SceneListPage.ets:1196` — ` 部`
- `pages/SceneListPage.ets:1321` — `筛选 · `
- `pages/SceneListPage.ets:1339` — `已选 `
- `pages/SceneListPage.ets:1356` — `待整理 · `
- `pages/SceneListPage.ets:1357` — ` · 共 `
- `pages/SceneListPage.ets:1357` — ` 条`
- `pages/SceneListPage.ets:1581` — `将删除 `
- `pages/SceneListPage.ets:1581` — ` 条短片记录`
- `pages/SceneListPage.ets:1819` — `已选 `

### `pages/DedupePage.ets`（25 处）

- `pages/DedupePage.ets:85` — `找到 `
- `pages/DedupePage.ets:85` — ` 组重复`
- `pages/DedupePage.ets:87` — `扫描失败：`
- `pages/DedupePage.ets:226` — `时长 `
- `pages/DedupePage.ets:231` — `大小 `
- `pages/DedupePage.ets:305` — `已删除 `
- `pages/DedupePage.ets:305` — ` 条重复项`
- `pages/DedupePage.ets:308` — `删除失败：`
- `pages/DedupePage.ets:334` — `已合并 `
- `pages/DedupePage.ets:334` — ` 条到所选保留项`
- `pages/DedupePage.ets:336` — `合并失败：`
- `pages/DedupePage.ets:375` — ` 秒`
- `pages/DedupePage.ets:488` — `第 `
- `pages/DedupePage.ets:488` — ` 组`
- `pages/DedupePage.ets:491` — ` 条`
- `pages/DedupePage.ets:508` — `保留：`
- `pages/DedupePage.ets:638` — `保留《`
- `pages/DedupePage.ets:638` — `》，删除其余 `
- `pages/DedupePage.ets:638` — ` 条`
- `pages/DedupePage.ets:655` — `共 `
- `pages/DedupePage.ets:655` — ` 组 · 显示 `
- `pages/DedupePage.ets:656` — ` 组`
- `pages/DedupePage.ets:657` — `（时长差隐藏 `
- `pages/DedupePage.ets:657` — ` 组）`
- `pages/DedupePage.ets:658` — `　点封面选保留，长按看详情`

### `pages/PerformerListPage.ets`（23 处）

- `pages/PerformerListPage.ets:230` — `加载失败：`
- `pages/PerformerListPage.ets:298` — `加载失败：`
- `pages/PerformerListPage.ets:307` — ` 部`
- `pages/PerformerListPage.ets:466` — `共 `
- `pages/PerformerListPage.ets:466` — ` 人`
- `pages/PerformerListPage.ets:576` — `已更新 `
- `pages/PerformerListPage.ets:576` — ` 项`
- `pages/PerformerListPage.ets:580` — `更新失败：`
- `pages/PerformerListPage.ets:596` — ` 部`
- `pages/PerformerListPage.ets:601` — `加载候选失败：`
- `pages/PerformerListPage.ets:621` — `已合并 `
- `pages/PerformerListPage.ets:621` — ` 项`
- `pages/PerformerListPage.ets:625` — `合并失败：`
- `pages/PerformerListPage.ets:638` — `已删除 `
- `pages/PerformerListPage.ets:638` — ` 项`
- `pages/PerformerListPage.ets:642` — `删除失败：`
- `pages/PerformerListPage.ets:662` — `已保存到：`
- `pages/PerformerListPage.ets:662` — `保存失败：`
- `pages/PerformerListPage.ets:665` — `导出失败：`
- `pages/PerformerListPage.ets:678` — `共 `
- `pages/PerformerListPage.ets:678` — ` 人`
- `pages/PerformerListPage.ets:827` — `删除 `
- `pages/PerformerListPage.ets:827` — ` 个演员`

### `pages/StudioDetailPage.ets`（23 处）

- `pages/StudioDetailPage.ets:126` — `加载失败：`
- `pages/StudioDetailPage.ets:173` — `刷新失败：`
- `pages/StudioDetailPage.ets:190` — `作品 (`
- `pages/StudioDetailPage.ets:190` — `) · 搜索「`
- `pages/StudioDetailPage.ets:192` — `作品 (`
- `pages/StudioDetailPage.ets:303` — `没有可用的浏览器：`
- `pages/StudioDetailPage.ets:306` — `打开链接失败：`
- `pages/StudioDetailPage.ets:391` — `保存失败：`
- `pages/StudioDetailPage.ets:423` — `加载失败：`
- `pages/StudioDetailPage.ets:491` — `选择父工作室（`
- `pages/StudioDetailPage.ets:491` — `）`
- `pages/StudioDetailPage.ets:806` — ` 部作品`
- `pages/StudioDetailPage.ets:829` — ` 部`
- `pages/StudioDetailPage.ets:830` — ` 张`
- `pages/StudioDetailPage.ets:831` — ` 个`
- `pages/StudioDetailPage.ets:832` — ` 位`
- `pages/StudioDetailPage.ets:833` — ` 个`
- `pages/StudioDetailPage.ets:834` — ` 次`
- `pages/StudioDetailPage.ets:868` — `链接 (`
- `pages/StudioDetailPage.ets:898` — `标签 (`
- `pages/StudioDetailPage.ets:947` — ` 部作品`
- `pages/StudioDetailPage.ets:1013` — `没有匹配「`
- `pages/StudioDetailPage.ets:1013` — `」的作品`

### `pages/PerformerScrapePage.ets`（22 处）

- `pages/PerformerScrapePage.ets:347` — `刮削器加载失败：`
- `pages/PerformerScrapePage.ets:375` — `刮削失败：`
- `pages/PerformerScrapePage.ets:448` — ` 个源均失败`
- `pages/PerformerScrapePage.ets:450` — `；`
- `pages/PerformerScrapePage.ets:450` — `：`
- `pages/PerformerScrapePage.ets:471` — `读取 BOX 源失败：`
- `pages/PerformerScrapePage.ets:779` — `名字未变`
- `pages/PerformerScrapePage.ets:779` — `，已添加 `
- `pages/PerformerScrapePage.ets:779` — ` 个别名`
- `pages/PerformerScrapePage.ets:780` — `已写入名字 `
- `pages/PerformerScrapePage.ets:781` — `写回成功　`
- `pages/PerformerScrapePage.ets:782` — `　标签 `
- `pages/PerformerScrapePage.ets:783` — `，已新建 `
- `pages/PerformerScrapePage.ets:783` — ` 个`
- `pages/PerformerScrapePage.ets:784` — `　链接 `
- `pages/PerformerScrapePage.ets:786` — `　保留原有资料 `
- `pages/PerformerScrapePage.ets:786` — ` 项`
- `pages/PerformerScrapePage.ets:791` — `写回失败：`
- `pages/PerformerScrapePage.ets:959` — `BOX 源刷新失败，显示的是上次的列表：`
- `pages/PerformerScrapePage.ets:977` — `读取 BOX 源失败：`
- `pages/PerformerScrapePage.ets:1154` — `来源：`
- `pages/PerformerScrapePage.ets:1182` — `别名 `

### `pages/TagsPage.ets`（22 处）

- `pages/TagsPage.ets:250` — `已新建标签：`
- `pages/TagsPage.ets:259` — `新建失败：`
- `pages/TagsPage.ets:383` — `刷新失败：`
- `pages/TagsPage.ets:469` — `已更新 `
- `pages/TagsPage.ets:469` — ` 项`
- `pages/TagsPage.ets:473` — `更新失败：`
- `pages/TagsPage.ets:486` — `已删除 `
- `pages/TagsPage.ets:486` — ` 项`
- `pages/TagsPage.ets:490` — `删除失败：`
- `pages/TagsPage.ets:510` — `已保存到：`
- `pages/TagsPage.ets:510` — `保存失败：`
- `pages/TagsPage.ets:513` — `导出失败：`
- `pages/TagsPage.ets:532` — ` 部`
- `pages/TagsPage.ets:536` — `加载候选失败：`
- `pages/TagsPage.ets:556` — `已合并 `
- `pages/TagsPage.ets:556` — ` 项`
- `pages/TagsPage.ets:560` — `合并失败：`
- `pages/TagsPage.ets:573` — `共 `
- `pages/TagsPage.ets:573` — ` 个`
- `pages/TagsPage.ets:702` — ` 部短片`
- `pages/TagsPage.ets:809` — `删除 `
- `pages/TagsPage.ets:809` — ` 项`

### `pages/TagDetailPage.ets`（20 处）

- `pages/TagDetailPage.ets:131` — `加载失败：`
- `pages/TagDetailPage.ets:173` — `刷新失败：`
- `pages/TagDetailPage.ets:199` — `加载下一页失败：`
- `pages/TagDetailPage.ets:306` — `保存失败：`
- `pages/TagDetailPage.ets:372` — `加载候选失败：`
- `pages/TagDetailPage.ets:438` — `加载标签列表失败：`
- `pages/TagDetailPage.ets:454` — `已选保留：`
- `pages/TagDetailPage.ets:454` — `，再选要并入的标签`
- `pages/TagDetailPage.ets:519` — `合并失败：`
- `pages/TagDetailPage.ets:565` — ` 部短片`
- `pages/TagDetailPage.ets:695` — `父标签 (`
- `pages/TagDetailPage.ets:787` — `选择父标签（可多选，`
- `pages/TagDetailPage.ets:787` — ` 已选）`
- `pages/TagDetailPage.ets:967` — `保留：`
- `pages/TagDetailPage.ets:982` — `已选并入 `
- `pages/TagDetailPage.ets:982` — ` 个`
- `pages/TagDetailPage.ets:1060` — `保留：`
- `pages/TagDetailPage.ets:1064` — `并入（`
- `pages/TagDetailPage.ets:1064` — ` 个）：`
- `pages/TagDetailPage.ets:1145` — ` 部短片`

### `pages/GroupsPage.ets`（18 处）

- `pages/GroupsPage.ets:196` — `加载失败：`
- `pages/GroupsPage.ets:223` — `已新建集合：`
- `pages/GroupsPage.ets:227` — `新建失败：`
- `pages/GroupsPage.ets:259` — ` 部短片`
- `pages/GroupsPage.ets:407` — `刷新失败：`
- `pages/GroupsPage.ets:511` — `已更新 `
- `pages/GroupsPage.ets:511` — ` 项`
- `pages/GroupsPage.ets:515` — `更新失败：`
- `pages/GroupsPage.ets:528` — `已删除 `
- `pages/GroupsPage.ets:528` — ` 项`
- `pages/GroupsPage.ets:532` — `删除失败：`
- `pages/GroupsPage.ets:552` — `已保存到：`
- `pages/GroupsPage.ets:552` — `保存失败：`
- `pages/GroupsPage.ets:555` — `导出失败：`
- `pages/GroupsPage.ets:566` — `共 `
- `pages/GroupsPage.ets:566` — ` 个`
- `pages/GroupsPage.ets:807` — `删除 `
- `pages/GroupsPage.ets:807` — ` 个合集`

### `pages/ScanPage.ets`（18 处）

- `pages/ScanPage.ets:84` — `失败：`
- `pages/ScanPage.ets:85` — `扫描失败：`
- `pages/ScanPage.ets:98` — `读取库路径失败：`
- `pages/ScanPage.ets:150` — `将扫描 `
- `pages/ScanPage.ets:150` — ` 个文件夹，其余目录不受影响。`
- `pages/ScanPage.ets:172` — `失败：`
- `pages/ScanPage.ets:173` — `扫描失败：`
- `pages/ScanPage.ets:196` — `\n范围：已选 `
- `pages/ScanPage.ets:196` — ` 个文件夹`
- `pages/ScanPage.ets:223` — `失败：`
- `pages/ScanPage.ets:224` — `清理失败：`
- `pages/ScanPage.ets:331` — `已选 `
- `pages/ScanPage.ets:331` — ` 个`
- `pages/ScanPage.ets:491` — `已选 `
- `pages/ScanPage.ets:491` — ` 个`
- `pages/ScanPage.ets:541` — `只清理已选的 `
- `pages/ScanPage.ets:541` — ` 个文件夹`
- `pages/ScanPage.ets:629` — `上次操作：`

### `pages/GroupDetailPage.ets`（17 处）

- `pages/GroupDetailPage.ets:104` — `没有可用的浏览器：`
- `pages/GroupDetailPage.ets:107` — `打开链接失败：`
- `pages/GroupDetailPage.ets:124` — `加载失败：`
- `pages/GroupDetailPage.ets:167` — `刷新失败：`
- `pages/GroupDetailPage.ets:192` — `加载下一页失败：`
- `pages/GroupDetailPage.ets:297` — `导演 `
- `pages/GroupDetailPage.ets:452` — `保存失败：`
- `pages/GroupDetailPage.ets:462` — `将删除「`
- `pages/GroupDetailPage.ets:462` — `」。集合里的短片不会被删除，只是解除关联。确定继续？`
- `pages/GroupDetailPage.ets:489` — `删除失败：`
- `pages/GroupDetailPage.ets:521` — `加载失败：`
- `pages/GroupDetailPage.ets:611` — ` 部短片`
- `pages/GroupDetailPage.ets:618` — `时长 `
- `pages/GroupDetailPage.ets:884` — `标签 (`
- `pages/GroupDetailPage.ets:980` — `（`
- `pages/GroupDetailPage.ets:980` — `）`
- `pages/GroupDetailPage.ets:1091` — ` 部短片`

### `pages/ScrapePage.ets`（17 处）

- `pages/ScrapePage.ets:214` — `刮削器加载失败：`
- `pages/ScrapePage.ets:318` — `刮削失败：`
- `pages/ScrapePage.ets:374` — `读取文件名失败：`
- `pages/ScrapePage.ets:613` — `基础字段写回失败：`
- `pages/ScrapePage.ets:632` — `解析关联（`
- `pages/ScrapePage.ets:632` — ` 个标签）…`
- `pages/ScrapePage.ets:661` — `名字转 ID 失败：`
- `pages/ScrapePage.ets:686` — `标题未变　演员 `
- `pages/ScrapePage.ets:687` — ` · 标签 `
- `pages/ScrapePage.ets:688` — `标题已更新　演员 `
- `pages/ScrapePage.ets:689` — ` · 标签 `
- `pages/ScrapePage.ets:690` — `　保留原有：`
- `pages/ScrapePage.ets:692` — `　`
- `pages/ScrapePage.ets:697` — `关联字段写回失败：`
- `pages/ScrapePage.ets:1012` — `日期 `
- `pages/ScrapePage.ets:1013` — `   番号 `
- `pages/ScrapePage.ets:1014` — `   导演 `

### `pages/StudioListPage.ets`（17 处）

- `pages/StudioListPage.ets:251` — `已新建：`
- `pages/StudioListPage.ets:264` — `新建失败：`
- `pages/StudioListPage.ets:476` — `加载层级树失败：`
- `pages/StudioListPage.ets:541` — `刷新失败：`
- `pages/StudioListPage.ets:637` — `已更新 `
- `pages/StudioListPage.ets:637` — ` 项`
- `pages/StudioListPage.ets:641` — `更新失败：`
- `pages/StudioListPage.ets:654` — `已删除 `
- `pages/StudioListPage.ets:654` — ` 项`
- `pages/StudioListPage.ets:658` — `删除失败：`
- `pages/StudioListPage.ets:678` — `已保存到：`
- `pages/StudioListPage.ets:678` — `保存失败：`
- `pages/StudioListPage.ets:681` — `导出失败：`
- `pages/StudioListPage.ets:899` — `共 `
- `pages/StudioListPage.ets:899` — ` 个`
- `pages/StudioListPage.ets:1124` — `删除 `
- `pages/StudioListPage.ets:1124` — ` 项`

### `pages/IdentifyPage.ets`（14 处）

- `pages/IdentifyPage.ets:272` — `刮削器 · `
- `pages/IdentifyPage.ets:410` — `已在服务端开始识别，任务 ID：`
- `pages/IdentifyPage.ets:415` — `识别失败：`
- `pages/IdentifyPage.ets:416` — `识别失败：`
- `pages/IdentifyPage.ets:555` — `已选 `
- `pages/IdentifyPage.ets:555` — ` 个文件夹`
- `pages/IdentifyPage.ets:642` — `已选 `
- `pages/IdentifyPage.ets:642` — ` 个来源`
- `pages/IdentifyPage.ets:723` — `匹配顺序：`
- `pages/IdentifyPage.ets:970` — `已选 `
- `pages/IdentifyPage.ets:970` — ` 个`
- `pages/IdentifyPage.ets:1013` — `确定（`
- `pages/IdentifyPage.ets:1013` — ` 个）`
- `pages/IdentifyPage.ets:1068` — `刷新失败：`

### `pages/FantiaPage.ets`（13 处）

- `pages/FantiaPage.ets:125` — `这个 ID 没刮到内容：确认是作品页而不是列表页，或确认 ID 属于「`
- `pages/FantiaPage.ets:209` — `刮削失败：`
- `pages/FantiaPage.ets:322` — `基础字段写回失败：`
- `pages/FantiaPage.ets:361` — `名字转 ID 失败：`
- `pages/FantiaPage.ets:387` — `　`
- `pages/FantiaPage.ets:387` — `　演员 `
- `pages/FantiaPage.ets:388` — ` · 标签 `
- `pages/FantiaPage.ets:391` — `关联字段写回失败：`
- `pages/FantiaPage.ets:472` — `将按 `
- `pages/FantiaPage.ets:472` — ` 刮削`
- `pages/FantiaPage.ets:513` — `日期 `
- `pages/FantiaPage.ets:514` — `   番号 `
- `pages/FantiaPage.ets:525` — `（有则保留 · 无则写入）`

### `pages/FavoritesPage.ets`（10 处）

- `pages/FavoritesPage.ets:316` — `加载失败：`
- `pages/FavoritesPage.ets:353` — `加载失败：`
- `pages/FavoritesPage.ets:422` — `加载失败：`
- `pages/FavoritesPage.ets:500` — `加载失败：`
- `pages/FavoritesPage.ets:535` — `加载失败：`
- `pages/FavoritesPage.ets:815` — `作品 `
- `pages/FavoritesPage.ets:867` — ` 部`
- `pages/FavoritesPage.ets:888` — ` 部作品`
- `pages/FavoritesPage.ets:965` — `共 `
- `pages/FavoritesPage.ets:965` — ` 部`

### `pages/SceneFilterPage.ets`（10 处）

- `pages/SceneFilterPage.ets:123` — `已存在同名筛选「`
- `pages/SceneFilterPage.ets:123` — `」，覆盖它的条件？`
- `pages/SceneFilterPage.ets:166` — `删除已保存的筛选「`
- `pages/SceneFilterPage.ets:166` — `」？`
- `pages/SceneFilterPage.ets:239` — ` · 已选 `
- `pages/SceneFilterPage.ets:477` — `已显示前 `
- `pages/SceneFilterPage.ets:477` — ` 个，共 `
- `pages/SceneFilterPage.ets:478` — ` 个；上面输入关键字可缩小范围`
- `pages/SceneFilterPage.ets:505` — `已选 `
- `pages/SceneFilterPage.ets:505` — ` 项条件`

### `pages/SettingsPage.ets`（8 处）

- `pages/SettingsPage.ets:167` — `切换失败：`
- `pages/SettingsPage.ets:198` — `删除档案「`
- `pages/SettingsPage.ets:198` — `」？只删除本机保存的地址与 ApiKey，不影响服务器数据。`
- `pages/SettingsPage.ets:274` — `创建失败：`
- `pages/SettingsPage.ets:366` — `扫描失败：`
- `pages/SettingsPage.ets:593` — `当前地址：`
- `pages/SettingsPage.ets:721` — `内网 `
- `pages/SettingsPage.ets:726` — `外网 `

### `pages/PluginsPage.ets`（7 处）

- `pages/PluginsPage.ets:89` — ` 个插件 · `
- `pages/PluginsPage.ets:90` — ` 个任务`
- `pages/PluginsPage.ets:92` — `加载失败：`
- `pages/PluginsPage.ets:111` — `切换失败：`
- `pages/PluginsPage.ets:121` — `正在运行 `
- `pages/PluginsPage.ets:125` — ` 已执行`
- `pages/PluginsPage.ets:127` — `运行失败：`

### `pages/SearchPage.ets`（5 处）

- `pages/SearchPage.ets:144` — `搜索失败：`
- `pages/SearchPage.ets:159` — ` 部`
- `pages/SearchPage.ets:462` — ` 部`
- `pages/SearchPage.ets:469` — ` 部`
- `pages/SearchPage.ets:476` — ` 部`

### `pages/ServerSettingsPage.ets`（4 处）

- `pages/ServerSettingsPage.ets:107` — `连接成功，Stash 版本 `
- `pages/ServerSettingsPage.ets:109` — `连接失败：`
- `pages/ServerSettingsPage.ets:137` — `保存失败：`
- `pages/ServerSettingsPage.ets:166` — `当前档案：`

### `pages/StatsPage.ets`（4 处）

- `pages/StatsPage.ets:85` — ` 小时 `
- `pages/StatsPage.ets:85` — ` 分`
- `pages/StatsPage.ets:87` — ` 分钟`
- `pages/StatsPage.ets:121` — `加载失败：`

### `api/StashApi.ets`（3 处）

- `api/StashApi.ets:271` — `[NetHealth] 连续链路失败: `
- `api/StashApi.ets:512` — `网络错误: `
- `api/StashApi.ets:523` — `：`

### `common/Biometric.ets`（3 处）

- `common/Biometric.ets:37` — `认证未通过（`
- `common/Biometric.ets:37` — `）`
- `common/Biometric.ets:43` — `无法启动生物识别：`

### `pages/DataExportPage.ets`（3 处）

- `pages/DataExportPage.ets:121` — `已保存到：`
- `pages/DataExportPage.ets:124` — `保存失败：`
- `pages/DataExportPage.ets:128` — `导出失败：`

### `models/SceneFilter.ets`（2 处）

- `models/SceneFilter.ets:168` — `已启用 `
- `models/SceneFilter.ets:168` — ` 项条件`

### `pages/LoginPage.ets`（2 处）

- `pages/LoginPage.ets:93` — `连接成功，Stash 版本 `
- `pages/LoginPage.ets:96` — `连接失败：`

### `pages/ReleasesPage.ets`（2 处）

- `pages/ReleasesPage.ets:109` — `加载失败：`
- `pages/ReleasesPage.ets:111` — `联网刷新失败，显示本地缓存：`

### `components/BatchSelectBar.ets`（1 处）

- `components/BatchSelectBar.ets:34` — `已选 `

### `pages/HomePage.ets`（1 处）

- `pages/HomePage.ets:325` — `已看 `

### `pages/LibraryPage.ets`（1 处）

- `pages/LibraryPage.ets:115` — `计数加载失败：`
