# QFX GearBrief 品牌迁移说明

迁移日期：2026-12-15  
当前版本：**v2.3.62**（品牌迁移保留版本号，不自动递增）  
旧名：Inspect for EllesmereUI  
新品牌：**QFX GearBrief**  
CurseForge 项目 ID：`1735274`（保持不变）  
GitHub 仓库：`zhufei1000/InspectForEllesmereUI`（仓库名保持不变，避免已有下载、Issue 和 Source 链接失效）

本文记录本次从 Inspect for EllesmereUI 到 QFX GearBrief 的完整改名、兼容迁移、工具与流程变更、验证证据及上线/回滚步骤。[原始审阅稿](curseforge_listing_review_20261215.md) 保留为历史建议文档；其中“先只改展示层、暂不动文件夹/内部 ID”是当时的低风险选项，本次实际执行的是**完整品牌迁移加双向入口兼容与单向存档迁移**，以本文和实际代码为准。

## 1. 品牌与名称映射

| 项目 | 旧名称 | 当前名称 / 规则 |
| --- | --- | --- |
| 公开显示品牌 | Inspect for EllesmereUI | **QFX GearBrief** |
| CurseForge 标题 | Inspect for EllesmereUI - Gear & Item Level Inspector | **QFX GearBrief – Gear Inspector, BiS & Upgrade Finder** |
| CurseForge 项目 | Project ID `1735274`，旧 slug `inspect-for-ellesmereui` | Project ID 不变；slug 已改为 `qfx-gearbrief`，旧地址返回 200 并重定向到新地址 |
| 插件文件夹 | `InspectForEllesmereUI/` | **`QFXGearBrief/`** |
| TOC | `InspectForEllesmereUI.toc` | **`QFXGearBrief.toc`** |
| GitHub Release 标题 | Inspect for EllesmereUI `<tag>` | **QFX GearBrief `<tag>`** |
| 主安装包 | `InspectForEllesmereUI_<version>.zip` | **`QFXGearBrief_<version>.zip`**（ZIP 内唯一根目录 `QFXGearBrief/`） |
| 版本号 | v2.3.62 | 保持 **v2.3.62**；仅在维护者明确要求正式发版时再按约定处理版本与标签 |
| 插件标题 / 设置页 / 背包标签 | Inspect for EllesmereUI | **QFX GearBrief** |
| 背包适配 pluginID | 旧标识 | **`QFXGearBrief`** |
| 账号 SavedVariables | `InspectForEllesmereUIDB` | **`QFXGearBriefDB`** 为规范写入表；旧表保留声明与只读迁移来源 |
| 角色 SavedVariables | `InspectForEllesmereUICharacterDB` | **`QFXGearBriefCharacterDB`** 为规范写入表；旧表保留声明与只读迁移来源 |
| 管理中心 key | `InspectForEllesmereUI` | 先尝试 **`QFXGearBrief`**，旧中心/适配不识别时回退旧 key |
| 管理中心公开桥接全局 | `_G.InspectForEllesmereUIManagerAPI` | **`_G.QFXGearBriefManagerAPI`**；旧全局保留为兼容别名 |
| 管理中心底层 API | `_G.QFXAddonManagerAPI` | 保持原名不变 |
| 斜杠命令 | `/ifeui`、`/inspectforellesmereui` | 规范命令 **`/gearbrief`**、**`/qfxgearbrief`**；旧命令保留为同一处理函数的别名 |
| 嵌入数据命名空间 | 旧数据命名空间 | **`QFXGearBriefDataNS`**（`GearData/core.lua` 与懒加载生成数据同口径） |
| 单文件自包含数据插件 | 旧独立数据插件名 | **`QFXGearBriefData`**：目录、`QFXGearBriefData.toc`、`QFXGearBriefData.lua`、全局名一致 |
| 分体数据包 ZIP | `InspectForEllesmereUI_RecommendationData_<version>.zip` | **`QFXGearBrief_RecommendationData_<version>.zip`** |
| 分体数据 provider / 模块名 | `QFXGearData`、`QFXConsumableData` 及其 `_<spec>_<tag>` 模块 | **保持原名**；仅生成注释、manifest 状态和打包命名更新为 QFX GearBrief 口径 |
| GitHub Actions 上传 User-Agent | 旧发布标识 | `QFXGearBrief-release` |

保留旧名的地方仅限兼容入口、历史归档、原始 MIT 署名、旧项目链接/仓库名，以及迁移说明所需的旧名称引用；历史 `archive/` 文件不回写、不改名。

### 显示层与元数据

- [QFXGearBrief.toc](../QFXGearBrief.toc)：`Title` 改为 `QFX GearBrief`；`Notes`、`Notes-zhCN`、`Notes-zhTW` 更新为覆盖装等、装备检视、宝石附魔、耐久、属性、专精参考与背包提升；`Version` 仍为 `v2.3.62`；`Interface` 保持 `120100, 120007, 120105, 120107`。
- `Options.lua` 设置页 `displayName` 为 `QFX GearBrief`，原生设置分类保持可用。
- `RecommendationUpgradeDisplay.lua` 的 EllesmereUI Bags / Baganator 标签为 `QFX GearBrief`，pluginID 为 `QFXGearBrief`。
- `GearData/core.lua` manifest 的 `internalTest` 已改为 `false`；本地生成器同步输出 `internalTest=false`，数据包与单文件数据插件标题不再带 internal test 后缀。
- 公开文案统一使用 `QFX GearBrief`、`QFXGearBrief`、`QFXGearBrief_<version>.zip` 与规范的 `QFXGearBriefDB` / `QFXGearBriefCharacterDB` 名称。

## 2. 旧存档迁移语义

实现位于 [Compatibility.lua](../Compatibility.lua) 与 [RecommendationStats.lua](../RecommendationStats.lua)。TOC 同时声明新表和旧表：

```text
## SavedVariables: QFXGearBriefDB, InspectForEllesmereUIDB
## SavedVariablesPerCharacter: QFXGearBriefCharacterDB, InspectForEllesmereUICharacterDB
```

迁移规则：

1. **新表优先**：运行期读写统一使用 `QFXGearBriefDB` 与 `QFXGearBriefCharacterDB`，设置、按专精/玩法保存的自定义属性目标、并列标记、推荐模式与容差都写入新表。
2. **单向补齐**：在 `ADDON_LOADED`、`VARIABLES_LOADED` 以及首次创建角色存档表前调用迁移；仅当新表缺少某个**顶层键**时，把旧表该键的值复制到新表。新表已有键（包括已存在的空表等非 `nil` 值）不覆盖，不做嵌套表深合并。
3. **旧表只读**：插件不写入、不清空、不删除旧表，也不把新表值反向同步到旧表。TOC 保留两组 SavedVariables 声明，使游戏继续加载旧表作为迁移来源，也便于回滚。
4. **无旧数据**：旧表不存在时不会凭空创建旧表；新表在变量加载或首次写入时建立，随后按默认值补全。
5. **回滚边界**：旧表在升级后仍保持迁移前的内容（除非玩家或外部工具另行修改）。升级期间只写入新表的改动不会出现在旧表中，因此回滚后需要重新设置这些值，或在回滚前人工备份/迁移新表。

### 升级操作

1. 先退出游戏，备份 `WTF` 下相关 SavedVariables 文件，并把旧插件文件夹复制到游戏 `Interface/AddOns/` 之外的工作区备份目录。
2. 从 `_retail_/Interface/AddOns/` 移除旧 `InspectForEllesmereUI` 文件夹，避免新旧两份插件同时加载。
3. 安装 `QFXGearBrief` 文件夹（来自 `QFXGearBrief_<version>.zip`）后启动游戏。
4. 检查设置值、推荐模式、容差、自定义属性目标与并列标注是否出现在新界面中；检查 `/gearbrief`、`/qfxgearbrief` 及旧命令；可退出游戏后核对新、旧 SavedVariables 文件内容。
5. 保留旧 SavedVariables 至少一个稳定周期，再决定是否清理。

## 3. 命令与 QFX 插件管理中心

### 斜杠命令

- `Options.lua` 定义规范命令 `/gearbrief`、`/qfxgearbrief`，并把旧 `/ifeui`、`/inspectforellesmereui` 注册到同一处理函数。
- `SlashCmdList.QFXGearBrief` 为规范处理入口，`SlashCmdList.InspectForEllesmereUI` 为同一处理函数的兼容别名。
- 四个命令都不带参数时：`ManagerBridge.lua` 先尝试 `manager.OpenAddonSettings("QFXGearBrief", key)`；调用失败或返回 false（例如旧版管理中心只注册旧 key）时回退 `OpenAddonSettings("InspectForEllesmereUI", key)`；管理中心不可用时由原生处理函数打开游戏设置中的 `QFX Gear Brief` 分类。
- 四个命令带 `threshold N` 时都由同一原生处理函数解析并设置加权副属性比较容差（0–100）；管理中心接管只针对无参数打开设置页，不会截走 `threshold`。
- `_G.QFXGearBriefManagerAPI` 是规范公开桥接表，提供设置定义与 `OpenNativeSettings()`；`_G.InspectForEllesmereUIManagerAPI` 保留为兼容别名。`_G.QFXAddonManagerAPI` 是管理中心原有全局，名称不改。

### 管理中心与其他适配

- 管理中心侧已完成独立适配同步：保留 `InspectForEllesmereUI` 旧目录项/旧标题/旧图标映射与 CurseForge 摘要，同时新增独立的 `QFXGearBrief` 目录项、标题、项目图标映射与 CurseForge 映射，未修改管理中心核心 Catalog 路由。新旧只装其一时各显示一张可用卡片；两者同时存在时各显示一张卡片（正常迁移会移除旧目录）。
- QFX 管理中心扩展适配由管理中心侧单独维护；本仓库仅对公开桥接表、调用顺序与兼容别名负责。
- 分享/宏里保存的旧 `/ifeui`、`/inspectforellesmereui` 继续有效；新宏建议改用 `/gearbrief` 或 `/qfxgearbrief`。
- `QFXGearData`、`QFXConsumableData` 继续作为数据 provider；数据插件与主插件的数据交接不因品牌名变化而改 API。

## 4. 工具、打包与发布流水线变更

### 主插件打包、校验与上传

| 脚本 / 工作流 | 当前行为 |
| --- | --- |
| [tools/package_recommendations.py](../tools/package_recommendations.py) | 从根 `QFXGearBrief.toc` 派生插件名与版本；`--tag v2.3.62` 校验标签一致；输出 `dist/QFXGearBrief_2.3.62.zip`，ZIP 根固定为 `QFXGearBrief/`，仅收运行 Lua/TOC、`libs/`、`locales/`、`texture/`、`GearData/`、`LICENSE`。 |
| [tools/verify_packages.py](../tools/verify_packages.py) | 从根 TOC 派生规范根名，要求 ZIP 只有一个 `QFXGearBrief` 根与根目录 TOC，校验 TOC/XML 引用闭合及发布包洁净度。 |
| [tools/upload_curseforge.py](../tools/upload_curseforge.py) | 默认读取 `QFXGearBrief.toc`，默认 `--toc QFXGearBrief.toc`，User-Agent `QFXGearBrief-release`；项目 ID `1735274`、标签 `v2.3.62` 不变。 |
| [.github/workflows/release.yml](../.github/workflows/release.yml) | 标签/手动触发；Release 标题 `QFX GearBrief $RELEASE_TAG`；上传 glob `dist/QFXGearBrief_*.zip`；已发布 GitHub Release 资产不覆盖，CurseForge 同文件跳过。 |
| [.github/workflows/cf-verify.yml](../.github/workflows/cf-verify.yml) | 从 `QFXGearBrief.toc` 读取版本，检查 `dist/QFXGearBrief_*.zip`；探测 User-Agent 改为 `QFXGearBrief-release`。 |
| `check.yml` | 仍使用 `GearData` 目录和同一测试/打包命令；不进行数据抓取或自动刷新。 |

### 本地离线数据工具与数据构建

`tools/local_data/` 整体由 `.gitignore` 排除，只在本机维护使用，不进入仓库或插件发布包。工具不联网、不抓取远端站点，只解析本地提供的页面与索引；仓库中没有任何来源域名、链接清单、浏览器缓存或定时刷新工作流。

- 本地 GUI：`tools\local_data\collector_gui.bat` 或 `python -X utf8 tools\local_data\collector_gui.py`，标题「QFXGearBrief 数据工具」，保留本地解析、构建、校验打包、整包同步与可选的显式发布操作；发布相关勾选项默认关闭。
- 默认日志：`tools/local_data/out/logs/collector_<YYYYMMDD_HHMMSS_ffffff>.log`，记录命令、退出码与异常。
- 整包同步目标：`D:\World of Warcraft\_retail_\Interface\AddOns\QFXGearBrief`；同步前备份到 `archive/collector_client_sync`，由 `sync_runtime_copies.py` 以 `ADDON = "QFXGearBrief"`、新 TOC 与固定运行文件清单执行 SHA256 核对。`archive/` 仍是本地回滚资料，不纳入发布。
- 本地输入：`tools/local_data/in/auto/*.html`；`tools/local_data/page_index.json` 仅含 `file / specID / className / specName / mode / category` 六字段；可选 `tools/local_data/in/auto/pages_manifest.json` 提供 `retainedAt`。`tools/local_data/reference/*.csv` 是构建参考表，缺失时 `itemSources` 为空并警告。
- 分步解析：`python -X utf8 tools\local_data\parse_pages.py` → `tools/local_data/out/auto/*.intermediate.json` 与 `parse_summary.json`；记录与报告不写入来源或链接字段。
- 懒加载构建：`python -X utf8 tools\local_data\build_data.py --lazy` → `tools/local_data/out/lazy/GearData/{core.lua,sources.lua,spec_*.lua}` 与 `out/lazy/toc_lines.txt`；仓库内置目录继续叫 `GearData/`，TOC 仍引用 `GearData\core.lua` 等，不随品牌改目录名。
- 无人值守比较/部署：`python -X utf8 tools\local_data\ci_build.py --min-pages 300 --report build-report.json`；默认部署到仓库 `GearData/`，`--check-only` 只构建比较不改目录；忽略仅时间戳字段，页面不足或数据缺失时停止。`--force-deploy`、`--allow-remove` 可按需控制部署。
- 单文件数据插件：`python -X utf8 tools\local_data\build_data.py --single [--install <AddOnsDir>]` → `tools/local_data/out/single/QFXGearBriefData/{QFXGearBriefData.lua,QFXGearBriefData.toc}`。显示名、全局名与 manifest modules 值均为 `QFXGearBriefData`，manifest `internalTest=false`，对外仍提供 `QFXGearData` / `QFXConsumableData` 两个 provider。
- 分体数据包：`python -X utf8 tools\local_data\build_data.py --version 1.0.0` → `out/addons/QFXGearData/`、`QFXConsumableData/` 与 `QFXGearData_<spec>_<tag>/`、`QFXConsumableData_<spec>_<tag>/`；manifest `internalTest=false`，无 internal test 标题后缀；zip 为 `dist/QFXGearBrief_RecommendationData_<version>.zip`。
- 嵌入数据命名空间：懒加载与内置 `GearData/core.lua` 均使用 `QFXGearBriefDataNS`，生成注释品牌为 `QFXGearBrief`；数据 provider API 不变。

## 5. 文案与产品口径

CurseForge 可直接粘贴的新文案位于维护者本地的 `docs/cf_backup/` 目录（该目录由 `.gitignore` 排除，不随仓库发布）：

- `title.txt`：CurseForge 标题，52 字符（含连接号）。
- `summary.txt` / `summary_zh.txt`：英文 228 字符简介 / 中文简介。
- `listing_qfx_gearbrief_en.md` / `listing_qfx_gearbrief_zh.md`：英文 / 中文完整详情。
- `listing_qfx_gearbrief_combined.md`：线上单页直接粘贴版，英文完整版在前，分隔线后为完整中文版（中文标题降为 H3、小节降为 H4）；两份内容仅标题层级与分隔线不同，正文未增删。

原有 `cf_description_new.md`、`cf_description_old.md`、`cf_summary_new.txt`、`cf_summary_old.txt`、`cf_changelog_2359.md` 作为更名前历史备份保留，不再作为发布口径；[原始审阅稿](curseforge_listing_review_20261215.md) 不改写。

对外口径：

- **并列标记仅显示**：点击相邻属性分隔线只在优先级显示中标 `≈`，不改变参考顺序、属性权重或提升评分。
- **自定义属性目标仅追踪**：显示当前评级与目标差距和达成条，不参与推荐权重或背包提升评分。
- **容差范围**：`threshold N` 只控制加权副属性比较的容差（0–100）；排名、装等、升级轨道、套装与唯一限制按各自逻辑判断。
- **推荐是参考**：使用随包附带、按专精整理的参考推荐；不是硬性规则、DPS 模拟、实时榜单或官方验证结果；可选内容因专精、赛季、玩法而异，参考更新时间在可用时显示。
- **提升是辅助判断**：不是模拟，不承诺战利品收益；部分路径按参考排名、装等或升级轨道上限判断。
- **不使用错误宣传**：不写评分产品名式误称、不把旧版本功能标作旧版本“新增”、不写绝对化保证或保证搜索排名。
- **EllesmereUI 是可选搭配**：插件独立可用，不隶属也不代表 Blizzard、EllesmereUI 或 Baganator。
- **原始署名保留**：QFX（群飞轩）维护；基于星野緣·羅寧原版 Inspect for EllesmereUI（MIT）；包含基于 TinyInspect 与 TinyInspect-Remake 的代码；[LICENSE](../LICENSE) 中声明保持。

## 6. 验证记录

### 已完成的本地自动化验证（品牌迁移构建，v2.3.62）

| 检查 | 结果 |
| --- | --- |
| 工具/打包脚本 `py_compile` | 全部通过 |
| `test_sync_runtime_copies` | 4/4 通过 |
| 本地工具 CLI 自检 | `parse_pages.py --help`、`build_data.py --help`、`ci_build.py --help` 均通过；GUI `--selftest --no-release` 退出码 0 |
| 中性合成 fixture 解析/构建 | 4 个页面解析成功（`parsed=4, failed=0`），中间记录无来源/链接字段；懒加载构建 `0→4`、2 modules 通过，未联网、未部署真实 `GearData/` |
| 去来源标识扫描 | 工作区、工具目录、工作流、归档、构建包扫描后无残留；工作流已无外部网络采集或定时数据刷新入口 |
| `package_recommendations.py` + `verify_packages.py` | 通过；77 个文件，唯一根 `QFXGearBrief`，`QFXGearBrief_2.3.62.zip` |
| `python tests/run_recommendation_tests.py --lazy-dir GearData --real-data --aggregate` | 全量通过（含迁移、11 种语言 × 原生/EUI、80 组真实数据等回归） |
| 文档与 Markdown 相对链接检查 | 通过：更新/新增的 8 个文档共 48 个相对链接均指向现有目标；合并版与英文/中文单文件逐行比对一致，`title.txt` 52 字符、`summary.txt` 228 字符、`summary_zh.txt` 102 字符 |
| 品牌素材校验 | `verify_assets.py` PASS：图标 512×512 / 256×256 RGBA，5 张宣传图均 1600×900 RGB；推荐/目标图已改为专精参考措辞，哈希与 [素材 manifest](media/qfx-gearbrief/manifest.md) 一致 |
| 本地客户端同步 | 旧安装已备份到 `archive/client_pre_qfxgearbrief_20261215_103517/`（备份中仅标识注释已中性化）；最终用 `QFXGearBrief_2.3.62.zip` 安装到 `_retail_/Interface/AddOns/QFXGearBrief`（77 文件，逐文件哈希一致），旧目录已移出 AddOns，`WTF` 未修改 |
| QFX 管理中心适配 | 源与已安装各 4 个文件同步并备份；`luac -p` 与隔离 Lua 桩回归通过：只装新旧之一各注册对应卡片，新旧并存各注册一张，新旧 CurseForge 摘要均映射项目 `1735274` |
| CurseForge 项目展示 | 已通过作者后台保存并从公开页核验：标题、slug `qfx-gearbrief`、228 字符简介、去来源措辞的英文+中文合并详情、最终图标、5 张新图库图与说明（“Recommendations & stat targets”已更新为中性文案并保持 Feature Media，封面不变）；后台项目数据为 `primaryCategoryId=1055`（Tooltip）、`subCategoryIds=[1009]`（Bags & Inventory）；旧地址 200 重定向至新地址。未上传新插件 ZIP、未改动现有 v2.3.62 文件 |

自动化测试使用模拟客户端 API 和本地数据；本地客户端已同步，但实际游戏内逐项验证尚未执行。CurseForge 展示元数据已实际保存并公开核验，不等于正式发布了新插件文件。

### 发版前仍需执行的真实验证

以下游戏内验证尚未完成；本地客户端已安装新目录，待启动游戏后按清单检查。

1. **全新安装**：已在实际客户端 `_retail_/Interface/AddOns/` 完成文件安装与根目录/TOC 核对；进入游戏后确认插件列表只出现 `QFX GearBrief`，无重复旧插件。
2. **旧版升级**：保留旧 `WTF` SavedVariables，移除旧文件夹后安装新目录；检查账号设置、角色推荐模式、容差、自定义属性目标与并列标记的迁移；确认新表优先、旧表内容不变、重载不重复覆盖。
3. **命令与管理中心**：逐一测试 `/gearbrief`、`/qfxgearbrief`、`/ifeui`、`/inspectforellesmereui`，分别无参数打开设置/管理页与 `threshold N`（含 0、100 与非法值）；分别测试新版管理中心、仅识别旧 key 的中心版本和无管理中心环境。
4. **界面与功能**：英文/简中/繁中、原生/EllesmereUI 样式、高 UI 缩放；角色/观察面板、推荐切换、宝石附魔星号、升级轨道、制造品质、晋升毒液铸造标记、套装、耐久、属性与悬停提示。
5. **背包提升**：暴雪背包、EllesmereUI 背包与 Baganator 的绿色箭头和“装备提升 / Gear upgrade”提示行；确认 `threshold` 仅影响加权副属性比较，不影响并列标注或自定义目标。
6. **真实发布环境**：只有在维护者批准正式发布并确定版本/标签后，才执行真实上传；验证 CurseForge 标题、简介/详情、图标、图库、分类、文件根目录、版本与项目 `1735274` 的旧用户更新路径。搜索排名与审核时间不作保证。

## 7. 上线步骤

1. **确认变更与版本**：审阅合并后的工作区 diff，确认版本仍为 `v2.3.62` 或按正式发布决定处理新版本；检查 `git status`，确保没有把 `archive/`、`dist/`、本地凭据、本地临时输入或缓存带入提交。不要提交或推送，除非任务明确要求正式发布。
2. **执行本地门禁**：

   ```sh
   python -m pip install -r tests/requirements.txt
   python tests/run_recommendation_tests.py --lazy-dir GearData --real-data --aggregate
   python tools/package_recommendations.py --tag v2.3.62
   python tools/verify_packages.py dist/QFXGearBrief_2.3.62.zip
   ```

3. **完成真实客户端检查**：本地游戏已备份旧目录并安装 `QFXGearBrief`（仅运行文件，77 文件；`WTF` 未改），仍需启动游戏按第 6 节清单验证并记录结果，确认旧 SavedVariables 可用于迁移与回滚。正式发布前不要把测试、文档、工具或凭据复制到 `AddOns`。
4. **更新 CurseForge 展示（已完成元数据更新）**：现有项目 `1735274` 已保存新标题、228 字符简介与本地 `docs/cf_backup/listing_qfx_gearbrief_combined.md` 合并详情；已上传 [docs/media/qfx-gearbrief/](media/qfx-gearbrief/) 的最终图标与 5 张图库图；项目分类为 `Tooltip` 主分类、`Bags & Inventory` 附加分类，slug 为 `qfx-gearbrief`，旧 URL 重定向。新构建 ZIP 尚未上传，待正式发版步骤处理。
5. **正式发版（仅在明确批准后）**：注意现有 `v2.3.62` 可能已经有已发布的 GitHub Release/tag；已发布 Release 的资产受工作流保护，不应移动或强推旧标签。若决定复用同版本，需要先确认 GitHub/CurseForge 的发布策略；若按正式发版递增版本，则同步更新 TOC 版本与日期后再提交并创建对应标签。发布流程会校验标签与 TOC 一致、运行测试、打包校验、生成 `SHA256SUMS.txt`、发布 GitHub Release，并在配置 `CF_API_TOKEN` 时上传 CurseForge；同文件已存在或未配置 Token 时自动跳过相应上传。
6. **发布后核验**：从 CurseForge 公共页与 GitHub Release 下载实际 ZIP，核对根目录、TOC、版本、文件清单与 SHA256；用公开下载包再跑一次安装/升级 smoke check；确认旧项目 `1735274` 更新流、旧命令、存档迁移和可选集成正常；检查新项目页是否仍有旧品牌路径或错误宣传。

### 回滚

- 停止游戏，移走/删除 `QFXGearBrief` 文件夹，恢复已备份的旧 `InspectForEllesmereUI` 文件夹；由于旧 SavedVariables 仍在且未被插件修改，旧版可直接读取它们。
- 升级后仅写入新表 `QFXGearBriefDB` / `QFXGearBriefCharacterDB` 的更改不会自动回流到旧表；需要保留时先备份或人工迁移。不要在没有备份时删除任一新旧 SavedVariables 文件。
- 本地发布资产按 `dist/` 中已校验包保留；如已实际上传并被公开验证，后续撤包/替换需遵守平台与版本标签规则，不能通过移动已发布 Git 标签覆盖旧资产。
