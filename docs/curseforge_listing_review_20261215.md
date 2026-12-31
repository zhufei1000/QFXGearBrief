# Inspect for EllesmereUI · CurseForge 命名、简介与检索审阅

审阅日期：2026-12-15  
审阅版本：v2.3.62（不改版本号、不改插件运行文件）  
线上项目：[CurseForge — Inspect for EllesmereUI - Gear & Item Level Inspector](https://www.curseforge.com/wow/addons/inspect-for-ellesmereui) · Project ID 1735274

> 本文只做产品/宣传审阅并给出可直接粘贴的文案草稿。当前工作区只新增这份审阅稿，没有修改 TOC、Lua、README、CurseForge 或任何安装包。

---

## 1. 先给结论

这个插件已经不只是“Inspect”：

- 角色面板 / 观察面板：装等、装备列表、宝石、附魔、耐久、升级轨道、制造品质、晋升毒液铸造、套装摘要、装备属性统计。
- 推荐视图：按当前专精在大秘境与团本之间切换，显示 BIS / TOP1–TOP3 / N/R、排名提示、物品掉落来源、宝石、附魔、消耗品与装饰。
- 装备提升：扫描身上背包，结合当前专精、已装备物品、参考副属性分布、升级轨道上限、武器组合、套装阈值与唯一装备限制，在暴雪背包、EllesmereUI 背包和 Baganator 标出绿色箭头，并写入物品提示。
- 属性追踪：自定义副属性目标与达成条，以及把相邻两项属性标成并列的显示辅助。

因此，**“Inspect for EllesmereUI”适合作为历史项目名和内部 ID，不适合继续作为主要宣传名**。它把第三方 UI 品牌放在最醒目的位置，容易让人以为是 EllesmereUI 的必需子插件，也盖住了“装等 / 推荐 / 背包提升”这些更有搜索意图的功能。

推荐对外品牌名：

> **QFX GearBrief**  
> CurseForge 标题：**QFX GearBrief – Gear Inspector, BiS & Upgrade Finder**

- `GearBrief` = 把装备情况汇成一眼能看懂的简报；贴合紧凑面板、观察、推荐和提升判断。
- `QFX` 是作者已有的项目家族前缀（QFX Talent Data、QFX Mythic Rank Data 等），可累积自己的品牌认知。
- 尾部关键词把 “Gear Inspector / BiS / Upgrade Finder” 放到标题中，比重复出现 Inspect / Inspector 更能覆盖不同说法。
- 本次检索中，GearSight、GearPilot、GearScope、GearLens、GearScout、GearInsight 都已有同名或近似的 WoW 插件；`GearBrief`、`GearDeck`、`GearTune` 未见到同名 WoW 插件结果。这不是正式商标检索，但作为命名筛选已经够用。
- 备选：`QFX GearDeck`（面板/仪表盘感更强）、`QFX GearTune`（更强调优化和调校）。

**建议先只改显示品牌，不立刻改文件夹和内部 ID。** 这样现有用户可通过 CurseForge 项目 1735274 无缝更新，不会丢设置，也不会破坏 QFX 管理中心、数据插件或其他适配。

---

## 2. 线上页面现状与问题优先级

截至 2026-12-15，页面显示：下载约 1,596、20 关注、创建约 2 个月、最近更新于 1 天前、Gallery 1 张。

### P0：最影响点击与转化的三件事

**1）项目图标不是 logo，而是一张文字截图的裁剪。**

- 当前图标是 256×256，内容为装备列表文字，缩到 CurseForge 搜索列表的 64px 时几乎无法辨认。
- 建议换成独立图标：一个清晰的视觉主体（如齿轮 + 放大镜/护盾），深色底、2–3 个主色、无小字；确保 256px、64px、32px 都能辨认。
- 新图标应和 `QFX GearBrief` 的新名字一起出现，不要继续使用旧版 UI 截图当头像。

**2）Gallery 只有一张 425×534 的旧界面截图，文件名还是哈希。**

- 当前文件名：`A7BED6F21EE343229D97D169DEAFC4F0.png`；内容为装备侧栏，有 BIS/TOP/N-R、宝石附魔和升级轨道，但尺寸小，看不到推荐面板、属性目标、背包绿色箭头和物品提示。
- 这是当前页面最明显的宣传短板：两个核心卖点在 Gallery 里完全不可见。
- 建议 5–6 张 16:9 截图（至少 1600×900，能 1920×1080 更好），上角或侧边加深色标题条，每张只讲一个卖点：

| 顺序 | 画面 | 图内标题示例 |
|---|---|---|
| 1 | 检视面板 + 推荐面板同屏（成品感最强） | See your gear. Find your next upgrade. |
| 2 | 装等 / 宝石 / 附魔 / 升级轨道 / 套装与耐久近景 | Every slot. Every detail. |
| 3 | 推荐面板：BIS、TOP3、消耗品、属性目标 | Reference picks for your spec. |
| 4 | 背包绿色箭头 + 提示里的 Gear upgrade 行 | Upgrades already in your bags. |
| 5 | 设置页 / QFX 管理中心 + 可选 EllesmereUI 样式 | Fits your UI. Works standalone. |
| 6 | 中英文界面并列，或升级轨道/专精切换示意 | Built for your language and spec. |

- 每张图换成有意义的文件名，例如 `01-inspect-and-recommendations.jpg`；使用同一套字体、描边、角标和主色。
- 第一张必须让人不用读详情就明白：这是“看装备 + 找提升”的一体化面板，不是单纯的装等小工具。

**3）当前标题把旧品牌放前面，且内部名称和公开标题不一致。**

- TOC `## Title` 是 `Inspect for EllesmereUI`；设置页 `displayName` 和 EllesmereUI 背包 `pluginLabel` 仍是旧名；只有 CurseForge 页面和部分发布文案用了长标题 `... - Gear & Item Level Inspector`。
- 长标题里 `Inspect` 与 `Inspector` 重复，`EllesmereUI` 占前半段，对独立用户和“gearinspect / item level / gear upgrade / bis”这些意图不够友好。
- 公开页的标题和文档改了，TOC、设置页标题、README、Release 标题也应同步；否则玩家在游戏内插件列表里找不到 CurseForge 上看到的新名字。

### P1：文案可信度与产品一致性

**4）简介和详情仍把 2.3.59 当“新增”。** 当前已是 2.3.62；`new in 2.3.59`、`2.3.59 新增` 会很快显得久未维护，建议宣传文案不写版本号，把变更历史放到 Changelog。

**5）“Also searched as ... gear score check ...”属于不自然的堆词，而且不准确。** 插件不做 GearScore，只显示物品等级、推荐与提升判断。用自然语言写功能和结果，不再写“Also searched as ...”。关键词应出现在标题、简介、功能小标题和正文里，而不是“搜索别名”句子。

**6）属性并列功能目前只改变显示，和宣传口径有差距。**

- `RecommendationPanel.lua` 第 126–128 行只根据 `StatPrioritiesTied` 显示 `≈` 或 `>`；
- `RecommendationStats.lua` 第 69–82 行只保存/读取 `CharacterDB...ties`；
- 全项目没有在推荐排序、属性权重或 `RecommendationUpgrades.lua` 的评分中使用这个 ties 数据。
- 所以不能宣传成“让两项属性共享同一优先级并影响推荐/提升计算”。在本次新版文案中已改为“把相邻属性标记为并列（≈）的显示辅助，不改变评分”。如果要把它当旗舰功能宣传，代码侧需要让它真的参与比较。

**7）自定义属性目标只用于追踪，不参与提升评分。**

- `RecommendationStats.lua` 第 41–56 行保存 `statTargets`；
- `RecommendationUpgrades.lua` 第 281–296 行的权重来自推荐数据的 `statRanges.median`，没有读取自定义目标。
- 文案需要明确它是“目标追踪 / 达成条”，不能暗示调了目标就会改变背包提升结果或参考权重。

**8）装备提升文案有几处过满，需要降调。**

- “Per-specialization weights”实际来自数据里的参考副属性中位数剖面，不等于模拟器/玩家手动配权重；新版写“reference secondary-stat profile”。
- “Whole-loadout comparison ... never silently breaks another”中 `never` 太绝对；升级逻辑有较多边界和缺数据回退，新版改为“considers / helps account for”。
- “Candidates are scored at the best rank their track can reach”是简化说法；部分部位按轨道装等/物品等级比较，部分按 BIS 排名或权重比较，且可能是升级轨道排名、套装或限制优先于纯副属性收益。新版改为“在能读取时按轨道最高可达装等与属性比较；不同部位会用参考排名等规则”。
- “Tolerance N is the minimum secondary-stat gain for upgrade highlights”也不完全准确：阈值只控制加权副属性比较，排名/装等/升级轨道等路径不完全由它决定。新版写清“加权副属性比较的容差”。

**9）生成数据的公开元数据仍带测试标记，建议发布前修正。**

- `GearData/core.lua` 的 `MANIFEST` 中 `internalTest=true`、`patch="12.1.0"`；而各专精记录是 `testData=false`，`RecommendationUpgradeData.lua` 第 3 行又标注轨道数据取自 12.1.7.71263 的 Raidbots 固定数据。
- 这不一定导致运行错误，但在对外强调“verified / verified data”前，应由采集/构建脚本把 manifest 的发布状态和版本元数据统一；不要让公开包带 `internalTest=true`。
- 本次只记录，不改生成文件（它们由工具生成）。

**10）TOC `## Notes` 也缺少新功能关键词。**

- 现在只写装等、装备检视、宝石附魔、耐久和推荐；可补上 “gear upgrade finder / stats / BiS for Mythic+ & raid”。
- 这影响游戏内插件列表的信息完整度，也让各平台的插件描述落后于 CurseForge。

### 分类问题

当前 CurseForge 页面的分类是：`Addons / Tooltip / Unit Frames / Miscellaneous`。

- **Unit Frames 不贴切**：插件不提供单位框架，主要是角色/观察面板扩展、装备推荐和背包提升提示。
- 建议保留基础 `Addons`；加入 **`Bags & Inventory`**（背包提升箭头与背包扫描）；保留 `Tooltip`（提示里的 Gear upgrade 行）。`Miscellaneous` 可留可不留。
- 本次检查的 CurseForge 分类里没有单独的 Gear/Stats 类，别硬套。
- 游戏版本筛选当前最新文件是 Retail 12.1.7（含 12.1.5 / 12.1.0 / 12.0.7 元数据），与 TOC 一致；12.2.0 是 PTR/未来版本，不需要为了筛选面板提前标支持。保持 Screenshot/Gallery 不出现 Classic/Forever 内容。

---

## 3. 检索实测（只代表本次搜索结果）

2026-12-15 在已登录的 CurseForge 站内 WoW 搜索、`sortBy=relevancy` 下查看：

| 查询 | 当前项目位置 |
|---|---|
| `inspect` | 第 1 / 20 |
| `gear inspect` | 第 1 / 20 |
| `for EllesmereUI` | 第 10 / 20 |
| `bis recommendations` | 第 9 / 9 |
| `item level` | 前 20 未见 |
| `gear upgrade` | 前 20 未见 |
| `equipment inspector` | 全部结果中未见（结果仅 3 项） |

结论：

- 带 `inspect` 的短查询很强，说明当前标题的 `Inspect` 有效；
- 用户真正使用的 `item level`、`gear upgrade` 等意图搜不到，`for EllesmereUI` 也被大量同前缀插件挤到第 10；
- 改成 `Gear Inspector + BiS + Upgrade Finder` 能让标题覆盖更多真实意图，但搜索还受下载、关注、更新、点击、评价等影响，不能保证改名后一定第一；
- `GearScore` 不是插件功能，保留它只会带来错误点击和负评，应删掉。

---

## 4. 新名字与迁移范围（关键）

### 推荐显示名

- 主品牌：`QFX GearBrief`
- CurseForge 标题：`QFX GearBrief – Gear Inspector, BiS & Upgrade Finder`（52 字符，比现标题更短）
- 中文副标题：`QFX GearBrief — 装备检视、推荐与提升`
- 一句话：**看一眼装备，找到下一件提升。**

### 现在只改“展示层”的清单

- CurseForge 项目标题；Project ID 1735274 保持不变。改标题后核对新的站内 slug/URL，并同步 README / GitHub Release / 其他平台。
- `InspectForEllesmereUI.toc` 的 `## Title`、`## Notes`、`## Notes-zhCN`、`## Notes-zhTW`（下一次正式发布时改；本次不动版本）。
- `Options.lua` 的 `displayName`；`RecommendationUpgradeDisplay.lua` 的 `pluginLabel`；推荐面板/本地化文案里出现的展示品牌。
- `README.md`、发布说明、GitHub Actions 的 Release 标题、CurseForge 简介/详情/Gallery/Icon。
- LICENSE 保留原项目与 TinyInspect 版权声明，并在 README/简介 Credits 里继续写明“Based on original Inspect for EllesmereUI by 星野緣·羅寧 (MIT)”。改名不删署名。

### 先不要动的内部标识

- 文件夹与 TOC 文件名：`InspectForEllesmereUI/`、`InspectForEllesmereUI.toc`。
- SavedVariables：`InspectForEllesmereUIDB`、`InspectForEllesmereUICharacterDB`。
- 全局/兼容键：`InspectForEllesmereUI*`、`InspectForEllesmereUIManagerAPI`、`InspectForEllesmereUIRecommendationPanel`。
- QFX 管理中心 key：`"InspectForEllesmereUI"`（`ManagerBridge.lua`）。
- 背包插件注册 key/pluginID；QFX 数据插件接口 `QFXGearData`、`QFXConsumableData`。
- 斜杠命令 `/ifeui`、`/inspectforellesmereui`；可新增 `/gearbrief` 作为别名，旧的长期保留。
- GitHub 仓库名可以先不改，避免 Release 下载链接和文档大面积失效；等品牌稳定再评估。

这样，更新后旧存档直接沿用，玩家只会看到新名字；不需要做 SavedVariables 迁移。真正要改文件夹名时，再单独写迁移与兼容方案，不要和这次宣传改名一起做。

---

## 5. 可直接粘贴的 CurseForge 文案

### 5.1 英文简介（228 字符）

```text
WoW Retail gear assistant: inspect item level (ilvl), gems, enchants, sets, durability and stats; compare per-spec BiS references for Mythic+ and raids; spot bag upgrades with green arrows. Standalone or with EllesmereUI. EN/中文.
```

### 5.2 英文详细介绍

```markdown
## QFX GearBrief — See your gear. Find your next upgrade.

**A complete gear companion for World of Warcraft Retail.** Inspect every slot, compare specialization references for Mythic+ and raids, and see which items already in your bags deserve a second look — without leaving the game.

QFX GearBrief is an unofficial, standalone addon. It works with the default Blizzard UI and can use optional EllesmereUI styling when available.

### Inspect at a glance

- **Item level overview** — equipped item level and each slot in one readable list, for your character or any character you can inspect.
- **Gems and enchants** — gem icons and enchant information beside each item.
- **Upgrade info** — upgrade track and rank, crafted-quality indicators, Ascendant Venomforged markers and set summaries.
- **Character stats** — an optional equipment-stat overview; hover items for their full tooltips.
- **Durability** — durability for each equipped piece.

### Find upgrades already in your bags

Turn on your bags and let GearBrief flag the pieces worth checking:

- **Green arrows** in the default Blizzard bags, EllesmereUI Bags and Baganator.
- **Gear upgrade tooltip** — hovering a flagged item adds a "Gear upgrade" line.
- **Built around your character** — candidates are checked against your current specialization, equipped loadout and selected Mythic+ or raid profile, not item level alone.
- **Track- and craft-aware** — compares using the highest item level a piece can reach on its upgrade track where ratings can be read, and takes crafted quality into account where available.
- **Reference stat profile** — Crit, Haste, Mastery and Versatility are compared using your specialization's bundled secondary-stat profile.
- **Loadout checks** — considers equippable slot and type, weapon combinations, set thresholds and unique-equipped limits.
- **Adjustable tolerance** — use `/ifeui threshold N` to set the tolerance for secondary-stat comparisons (0–100).

### Recommendations for your specialization

Open an inspect panel and click **Recommended gear** to show or hide the recommendation view.

- Switch between **Mythic+** and **Raid** references.
- See **BIS**, **TOP1–TOP3** and **N/R** labels for your gear, with usage and item-source details in hover tooltips.
- Reference gems, enchants, consumables and embellishments where data is available.
- Set **custom targets** for your secondary stats and track progress with a completion bar.
- Click the divider between two adjacent stats to mark them as **tied (≈)** in the displayed priority. This is a display note for your own tracking; it does not change reference order or upgrade scoring.

### How to read the results

- Recommendations are **specialization reference picks, not rules**. A suggested item may not be best for your character, and available picks vary by specialization, season and content type. The panel shows the reference update time when available.
- Upgrade highlighting is a **decision aid, not a DPS simulation or a loot guarantee**. Some comparisons use the reference rankings, track caps or item level rather than a full stat calculation.
- **Custom stat targets and tie marks are tracking aids**. They do not retune the recommendation data or the upgrade-finder scoring.
- All reference data is bundled with the addon. No external tools or extra libraries are needed.

### Works with your UI

- Standalone layout for the default Blizzard UI.
- Optional EllesmereUI styling when EllesmereUI is enabled.
- Optional bag overlays for EllesmereUI Bags and Baganator.
- Optional QFX Addon Manager settings page when installed.

### Commands

- `/ifeui` or `/inspectforellesmereui` — open settings (or the QFX Addon Manager page when installed).
- `/ifeui threshold N` — set the secondary-stat comparison tolerance.

### Languages and compatibility

- Interface languages: English, Simplified Chinese and Traditional Chinese. Russian settings are partially translated; unlisted text falls back to English.
- World of Warcraft **Retail** only. See the Files tab for the currently supported game versions.
- The installed addon folder is still named `InspectForEllesmereUI` for update compatibility.

### Installation

1. Download the latest file from the Files tab.
2. Extract the `InspectForEllesmereUI` folder into `World of Warcraft/_retail_/Interface/AddOns/`.
3. Restart the game or type `/reload`.

### Support and credits

Found a bug or have a suggestion? Open an issue on the project's GitHub Issues page and include your specialization, content type, interface language and any error message.

Maintained by QFX (群飞轩). Based on the original Inspect for EllesmereUI by 星野緣·羅寧 (MIT), and includes code based on TinyInspect and TinyInspect-Remake; see LICENSE for attribution. Not affiliated with or endorsed by Blizzard Entertainment, EllesmereUI or Baganator.
```

### 5.3 中文简介

```text
正式服装备助手：检视装等、宝石、附魔、套装、耐久与属性；按专精对照大秘境/团本的 BiS 与参考装备；用绿色箭头找出背包里的提升件。可独立使用，也可搭配 EllesmereUI。支持简中/繁中/英文。
```

### 5.4 中文详细介绍

```markdown
## QFX GearBrief — 看一眼装备，找到下一件提升

**给《魔兽世界》正式服玩家的装备助手。** 检视每个部位，对照当前专精在大秘境与团本中的参考装备，并直接发现背包里值得进一步比较的提升件。

QFX GearBrief 是非官方独立插件，默认适配暴雪原生界面；安装并启用 EllesmereUI 时，也可使用其可选样式。

### 装备检视，一眼看清

- **装等总览**：在同一个列表里查看自己的装备等级与每个部位；也可用来查看其他可观察的玩家。
- **宝石与附魔**：每个部位旁显示宝石图标和附魔信息。
- **升级与套装**：升级轨道与等级、制造品质、晋升毒液铸造标记和套装摘要。
- **属性统计**：可选的装备属性总览；鼠标悬停物品可查看完整提示。
- **耐久度**：显示每个已装备部位的耐久。

### 背包里的提升，直接标出来

- **绿色箭头**：在暴雪默认背包、EllesmereUI 背包和 Baganator 中标记值得检查的物品。
- **物品提示**：悬停在被标记的物品上时，增加“装备提升”一行。
- **围绕你的角色判断**：结合当前专精、已装备组合以及所选的大秘境或团本参考，而不是只看装等。
- **考虑升级轨道与制造品质**：在能读取属性时，用物品在当前升级轨道上可达到的最高装等进行评估；可用时也计入制造品质。
- **专精参考副属性分布**：暴击、急速、精通和全能按当前专精随包附带的副属性参考分布比较。
- **整套配装检查**：考虑可装备部位与类型、武器组合、套装阈值和唯一装备限制。
- **可调容差**：输入 `/ifeui threshold N` 调整副属性比较容差（0–100）。

### 按专精查看推荐

打开观察面板，点击 **推荐装备**，即可显示或收起推荐视图。

- 在 **大秘境** 与 **团本** 参考之间切换。
- 查看装备的 **BIS**、**TOP1–TOP3** 与 **N/R** 标记；悬停可看排名与物品掉落来源。
- 在数据可用时，查看宝石、附魔、消耗品与装饰参考。
- 为副属性设置 **自定义目标**，用达成条追踪自己的进度。
- 点击两项相邻属性之间的分隔线，可在优先级显示中把它们标为 **并列（≈）**。这只是个人追踪用的显示标注，不会改变参考顺序或提升评分。

### 如何理解这些结果

- 推荐是 **按专精整理的参考搭配，不是硬性规则**。参考物品不一定最适合你的角色，可选内容会因专精、赛季与内容类型而变化；面板会在可用时显示参考更新时间。
- 装备提升标记是 **辅助判断工具，不是 DPS 模拟，也不保证战利品收益**。部分比较使用参考排名、升级轨道上限或物品等级，并非完整属性模拟。
- **自定义属性目标和并列标记用于追踪**，不会重新调整推荐数据或提升判断的评分。
- 所有参考数据已内置在插件中，不需要额外工具或另行安装依赖库。

### 兼容与可选搭配

- 可独立使用，适配暴雪默认界面。
- 启用 EllesmereUI 时，可使用可选的 EllesmereUI 样式。
- 可选支持 EllesmereUI 背包与 Baganator 的背包图标覆盖。
- 安装 QFX 插件管理中心时，可从管理中心打开设置页。

### 命令

- `/ifeui` 或 `/inspectforellesmereui`：打开设置；安装 QFX 插件管理中心时打开对应管理页。
- `/ifeui threshold N`：设置副属性比较容差。

### 语言与版本

- 界面语言：简体中文、繁体中文、英文。俄语目前只翻译部分设置项，其余文字会回退到英文。
- 仅支持《魔兽世界》**正式服**；当前支持的游戏版本请见 Files 页面。
- 为兼容已有安装与存档，插件目录名仍为 `InspectForEllesmereUI`。

### 安装

1. 从 Files 页面下载最新文件。
2. 将压缩包中的 `InspectForEllesmereUI` 文件夹解压到 `World of Warcraft/_retail_/Interface/AddOns/`。
3. 重新启动游戏，或输入 `/reload`。

### 支持与署名

发现 bug 或有建议？请在项目的 GitHub Issues 页面提交，并注明专精、内容类型、界面语言以及完整报错信息。

由 QFX（群飞轩）维护。基于星野緣·羅寧的原版 Inspect for EllesmereUI（MIT）开发，并包含基于 TinyInspect 与 TinyInspect-Remake 的代码；版权与署名详见 LICENSE。与暴雪娱乐、EllesmereUI 或 Baganator 无隶属或官方背书关系。
```

---

## 6. 上线前的执行顺序

1. **先做视觉资产**：独立图标 + 5–6 张新 Gallery，标题用新品牌 `QFX GearBrief`。
2. **统一展示层**：CurseForge 标题/简介/详情、TOC Title/Notes、Options `displayName`、背包 `pluginLabel`、README、Release 标题一起改；版本号仅在正式发版时按你的规则递增。
3. **CurseForge 分类**：保留 Addons、Tooltip；加入 Bags & Inventory；去掉 Unit Frames；Miscellaneous 可移除。
4. **同步修正复制文案中的两处产品口径**：属性并列只是显示标注；自定义目标是个人追踪，不参与评分。若以后让它们真正影响计算，再升级文案。
5. **发版前清理数据构建元数据**：把生成 manifest 的 `internalTest=true` 和 `patch=12.1.0` 对齐为正式发布状态，并运行既有测试与打包验证。
6. **发版后验证**：检查 CurseForge 搜索里 `gear inspect`、`item level`、`gear upgrade`、`bis`、`inspect` 的结果变化；检查旧项目链接/更新流仍能升级；游戏内 `/ifeui`、推荐面板按钮、背包箭头与三种语言显示正常。

### 参考证据（本地文件）

- TOC 的标题、简介与版本：[QFXGearBrief.toc](../QFXGearBrief.toc#L1-L12)
- CurseForge 当前长文案备份：本地 `docs/cf_backup/cf_description_new.md`（不随仓库发布）
- 设置页旧显示名：[Options.lua](../Options.lua#L273-L280)
- 背包标签旧显示名与插件 ID：[RecommendationUpgradeDisplay.lua](../RecommendationUpgradeDisplay.lua#L8-L12)
- 推荐面板按钮与打开方式：[RecommendationPanel.lua](../RecommendationPanel.lua#L780-L797)
- 属性并列仅显示/存储：[RecommendationStats.lua](../RecommendationStats.lua#L41-L82)、[RecommendationPanel.lua](../RecommendationPanel.lua#L113-L129)
- 提升评分使用参考分布而非自定义目标：[RecommendationUpgrades.lua](../RecommendationUpgrades.lua#L259-L300)
- 生成数据 manifest：[GearData/core.lua](../GearData/core.lua#L20)
- 轨道数据版本注明 12.1.7.71263：[RecommendationUpgradeData.lua](../RecommendationUpgradeData.lua#L1-L13)
- MIT 归属声明：[LICENSE](../LICENSE#L1-L8)
