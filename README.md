# QFX GearBrief

**看一眼装备，找到下一件提升。** 面向《魔兽世界》正式服的装备助手：检视装等、宝石、附魔、升级与套装，按专精对照大秘境与团本参考装备，并在背包中用绿色箭头标出值得进一步比较的物品。可独立使用，也可选配 EllesmereUI 样式和背包图标。

**See your gear. Find your next upgrade.** A World of Warcraft Retail gear assistant for inspecting item level, gems, enchants, upgrades, sets and stats, comparing per-specialization Mythic+ and raid references, and spotting bag upgrades with green arrows. Standalone, with optional EllesmereUI styling and bag overlays.

当前版本 / Current version：`v2.3.76`。正式服接口 / Retail interfaces（12.1.7）：`120107`；无限版接口 / Forever interface（1.60.1）：`16001`。

## 功能概览 / Features

### 装等与鼠标提示

- 输入 `/gearbrief` 打开独立设置窗口。“常用”集中管理装等、装备部位文字、耐久、升级进度、附魔、宝石、装备清单七个总开关。关闭某项会保留其详细设置。点击“详细设置”或左侧分类选择显示位置。点击作者上方的复制图标，按 Ctrl+C 复制打开配置的命令。
- “装等”集中设置角色与观察面板、装备清单、背包与银行、其他窗口、聊天和玩家鼠标提示。图标装等有通用位置和字号，也可在角色面板、观察面板、背包、银行、公会银行、商人、交易、拾取、拍卖行、ALT 换装和其他窗口分别指定九个锚点之一与 8–20 号字；各窗口的单独设置可选择“跟随通用”。角色面板的装等位置与字号在图标内、外两种布局下都生效。
- “升级进度”“附魔”“宝石”分别控制角色装备栏、自己的清单与观察对象清单。关闭装等后，角色图标旁仍可显示这些信息。角色装备栏的升级进度文字可单独设置九个锚点（或“自动”保持图标旁布局）与 8–20 号字（或跟随装等字号）；附魔、宝石图标继续保持原固定布局。
- 角色装备栏的耐久度百分比可单独设置九个位置锚点与 8–20 号字，位置和字号独立生效。
- “装等着色”下拉菜单可选择“按品质”或“按升级轨道”，角色和观察面板的装备图标与清单装等列共用此设置。按升级轨道时，探索者为灰色、冒险者为白色、老兵为绿色、勇士为蓝色、英雄为粉紫色、神话为橙色。可识别的制造纹章也使用对应颜色，其余装备显示白色，无需安装 EUI。
- “角色装等显示在图标外侧”默认开启。第一行从装备图标向外依次显示升级进度、装等和宝石插槽。默认进度跟随装等字号，左栏显示 `[3/6]311`，右栏显示 `311[3/6]`；进度改为固定锚点时，装等仍保留自己的自动外侧位置或单独指定位置。第二行显示精简附魔，其位置保持不变。悬停宝石或附魔可查看详情，无法匹配附魔物品时显示原装备和附魔文字。适用部位缺少附魔时显示红色“无附魔”。只有一行时垂直居中，主副手文字整体下移。关闭外侧模式后，装等回到图标内，升级进度和附魔显示在旁边。
- “装备清单”中的“玩家名称字体”和“装备名称字体”分别控制自己和观察对象装备列表的标题、装备名称。可选择客户端可用的内置字体及 LibSharedMedia 注册字体，选择默认字体可恢复当前界面样式。
- 新增图标默认开启。使用其他装等插件时，可手动关闭重复的位置。背包提升箭头独立工作。拍卖行只增强物品详情图标，搜索列表沿用游戏自带的装等列。
- 在“常用”中切换“装备部位文字”，在“部位文字”页分别设置背包、银行、公会银行、商人、交易、拾取、拍卖行、ALT 换装和其他窗口。关闭总开关会保留分类选择。部位名可脱离装等单独显示，角色面板不添加标注，观察面板保留原有部位文字。点击“部位文字颜色”色块可为所有图标统一选色，默认为白色；调色板使用 QFX 风格外观，并贴在色块旁弹出（可拖动，确认或取消生效），不再固定在屏幕中央。部位文字描边可选无描边（默认）、细描边或粗描边，所有部位名称共用，装等数字保留自己的描边。部位文字有通用位置与 8–20 号字，每个窗口也可单独选择九个锚点与字号（或跟随通用）。
- “在角色面板右侧显示装备清单”控制自己的装备清单及其推荐入口。“观察时对比双方装备属性”需要先开启观察对象清单，只在观察其他玩家时显示。“装等”中可分别设置观察图标与目标清单的装等列，系统和其他插件的数字独立显示。
- 这些设置不需要重载界面。聊天改动对新消息生效，公会新闻在刷新列表时生效，鼠标提示在下次指向玩家时更新。EllesmereUI 接管侧栏边框时隐藏原生直角边框选项。
- 聊天链接和“鼠标指向玩家”默认关闭。聊天只改变本地新消息的显示。鼠标提示显示平均装等，括号内为主副手较高装等，右侧为专精，后两项可分别关闭。战斗中或正在手动观察时不会主动发起鼠标观察。

### 装备检视与观察

- 角色面板与观察面板显示自己的或可观察玩家的装等总览、逐部位装备列表、宝石图标与附魔信息、耐久度。
- 升级信息包括升级轨道与等级、制造品质标记和晋升毒液铸造标记；支持套装摘要，以及可选的装备属性统计与完整物品提示。
- 推荐标记：**绿色 BIS / TOP1–TOP3**，**灰色 N/R**。附魔星号：绿色表示符合推荐，红色表示缺失或附魔不同，黄色表示暂时无法判断。
- 侧栏升级信息前缀中，晋升毒液铸造装备（包括符合条件的制造装备）以亮绿色标注；普通升级信息使用升级信息前缀颜色。
- 推荐视图按当前专精切换 **大秘境 / 团本**，显示 BIS、TOP1–TOP3、N/R、物品掉落来源，以及数据可用时的参考宝石、附魔、消耗品与装饰。
- 打开观察面板后点击 **推荐装备** 可显示或收起推荐视图。

### 背包提升识别

支持暴雪默认背包、EllesmereUI Bags、Baganator、Bagnon、NDui、ElvUI、ArkInventory 和 BetterBags。玩家背包中的提升装备会显示**绿色箭头**，物品提示中会增加“装备提升 / Gear upgrade”。箭头使用独立图层，显示在 QFX 装等和部位文字上方。银行不显示背包提升箭头。

在「背包 → 提升箭头」中可为账号统一设置位置、高度（12–32，默认 22）和高于 QFX 文字的层数（1–5，默认 1）。自动位置沿用各背包原有布局，Baganator 跟随宿主角标。也可手动选择九个位置之一。

- 在“装等”和“部位文字”页分别调整“背包”开关。两项都关闭时仍可显示提升箭头。
- Baganator 需要在图标角落设置中启用 QFX GearBrief 角标。NDui、ElvUI、Baganator、ArkInventory 和 BetterBags 自带的装等显示由各自的设置控制。如果看到两组数字，可关闭其中一套背包装等。ArkInventory 只适配当前角色的背包窗口，离线角色与银行窗口不会误标；BetterBags 只适配玩家背包容器，非玩家容器和免费格会被清空。

鼠标提示中的“装备提升”只附带触发绿箭头的原因。普通护甲跨轨道时显示“装等更优”，即使新装备当前装等更低。同轨道按副属性评分胜出时显示“属性更优”。武器和饰品按 DPS 或 HPS 胜出时分别显示“伤害更优”或“治疗更优”。仅能确认榜单顺序时显示“排名更高”。

判断会结合：

- 当前专精、已装备组合和所选的大秘境或团本参考；
- 在可读取时，物品在当前升级轨道上可达到的最高装等，以及可用时的制造品质；
- 戒指和项链按动态副属性评分判断提升，两枚戒指分别判断可否替换；
- 普通非套装护甲和武器跨轨道时优先高轨道。同轨道普通护甲按动态副属性评分比较，套装沿用原有规则；
- 可装备部位与类型、武器组合、套装阈值和唯一装备限制。

**戒指和项链**在同轨道、跨轨道、只有一件有轨道或两件都无轨道时，均按动态副属性评分比较。有升级轨道不再自动优先。TOP 和 BIS 排名仅供展示，不参与提升判断。

满品质制造戒指和项链按实际装等加 3 匹配对应的轨道上限。强化制造项链中，325 对应英雄 328，337 特例加 4 对应神话 341。折算仅用于认档，评分使用实际属性。非满品质制造品沿用纹章和装等区间判断。

**武器和饰品**按当前专精及玩法分别排名。输出和坦克的武器看 DPS，治疗的武器看 HPS。饰品只有坦克按使用率排名。提示中显示对应指标，DPS 和 HPS 是佩戴者的实战表现，无法直接换算为单件装备的提升幅度。

主手和副手单独排名。同轨道更换同类武器时按对应榜单比较，双手武器与主副手组合互换时仍按完整组合判断。饰品跨轨道也沿用饰品排名。同分时保留原榜单顺序，缺少实战数值的条目排在有数据的条目之后。

**动态副属性评分用于戒指、项链和同轨道普通护甲。** 按当前专精和玩法读取随包的 Archon 参考值，每项权重 = 1.00 + 0.50 × 该项参考值 ÷ 四项中的最高参考值。将暴击、急速、精通、全能的点数分别乘以对应权重后相加。最高需求属性每点计 1.50 分，缺少参考值的属性每点计 1.00 分。完全没有参考数据时直接比较副属性总点数。

普通掉落按可验证的轨道上限属性比较，制造品和无轨道装备按实际属性比较。带特效的戒指和项链也参与评分，只计常驻副属性，不估算触发收益。属性不可读时跳过比较。

`threshold N`（`N` 为 0–100）只控制 **加权副属性比较的容差**；参考排名、物品等级、升级轨道、套装与唯一装备等检查按各自规则判断。提升标记是辅助判断工具，不是 DPS 模拟，也不保证战利品收益。

### 属性目标、并列标注与结果口径

- 可在面板中为副属性设置 **自定义目标**，用达成条追踪当前评级与目标的差距。自定义目标 **只用于追踪**，不参与推荐权重或背包提升评分。
- 点击相邻两项属性之间的分隔线，可将它们标为 **并列（≈）**。该标记 **只影响显示**，不改变参考顺序、属性权重或提升评分。
- 推荐是按专精整理的参考搭配，不是硬性规则；可选内容会随专精、赛季与内容类型变化，面板在可用时显示参考更新时间。
- 随包数据是按专精整理的参考推荐，不等同于模拟器结果、实时榜单或官方验证；需要角色级优化时，可结合常用模拟工具判断。

## 安装 / Installation

1. 从 [Releases](https://github.com/zhufei1000/QFXGearBrief/releases) 下载正式服版 `QFXGearBrief_<version>.zip`（当前版本对应 `QFXGearBrief_2.3.76.zip`）。
2. 将压缩包中的 `QFXGearBrief` 文件夹解压到 `World of Warcraft/_retail_/Interface/AddOns/`。
3. 如果之前安装过旧名称版本，请先移除旧的 `InspectForEllesmereUI` 文件夹，避免新旧两份插件同时加载；角色存档中的旧 SavedVariables 会保留用于迁移。
4. 重新启动游戏，或在已有客户端中先退出到角色选择界面再重新进入；游戏内可输入 `/reload` 重载界面。

**无限版（Forever）**：下载 `QFXGearBrief_Forever_<version>.zip`（当前版本对应 `QFXGearBrief_Forever_2.3.76.zip`），安装到 `World of Warcraft/_forever_/Interface/AddOns/QFXGearBrief`（即把压缩包中的 `QFXGearBrief` 文件夹解压到 `_forever_/Interface/AddOns/`）。无限版与正式服版使用相同版本号（`v2.3.76`，TOC 接口 `16001`，游戏类型 `camelot`），压缩包根目录同样为 `QFXGearBrief/`，根目录 TOC 来自 `Forever/QFXGearBrief.toc`，只加载该 TOC 声明的模块；其 Notes 标注的功能范围为人物装备与观察清单、装等、耐久和附魔。正式服版仍安装到 `_retail_/Interface/AddOns/`，两个安装包请勿混用。

两个安装包都包含运行所需的库、语言、纹理与 [LICENSE](LICENSE)；正式服版另含内置推荐数据库 `GearData`。EllesmereUI、EllesmereUI 背包、Baganator、Bagnon、NDui、ElvUI、ArkInventory、BetterBags 与 QFX 插件管理中心均为可选搭配，不是安装依赖。

### 命令与设置

| 命令 | 作用 |
| --- | --- |
| `/gearbrief`、`/qfxgearbrief` | 打开独立设置窗口，保留本次登录期间上次查看的分页 |
| `/gearbrief quick` | 常用总开关 |
| `/gearbrief itemlevel`、`/gearbrief slots`、`/gearbrief durability` | 装等、部位文字、耐久 |
| `/gearbrief progress`、`/gearbrief enchants`、`/gearbrief gems` | 升级进度、附魔、宝石 |
| `/gearbrief panel`、`/gearbrief upgrades` | 装备清单、背包 |
| `/gearbrief character`、`/gearbrief mouse` | 兼容旧命令，进入装等页的角色或玩家鼠标提示设置 |
| `/gearbrief manager` | 打开管理中心对应页，未安装时回到独立设置窗口 |
| `/gearbrief threshold N`、`/qfxgearbrief threshold N` | 设置加权副属性比较容差（0–100） |
| `/ifeui`、`/inspectforellesmereui` | 兼容旧命令，与上面使用同一处理逻辑，同样支持 `threshold N` |

游戏设置里的 QFX GearBrief 分类和管理中心入口都可以打开独立窗口。拖动窗口标题可调整位置，按 Esc 关闭。战斗中窗口只读，脱战自动恢复。“背包”页的提升阈值按角色保存，其他显示开关沿用账号设置。

公开桥接表为 `_G.QFXGearBriefManagerAPI`，并保留 `_G.InspectForEllesmereUIManagerAPI` 兼容别名；`QFXAddonManagerAPI` 名称保持不变。

### 存档与旧版迁移

- 当前规范 SavedVariables：`QFXGearBriefDB`（账号级设置）与 `QFXGearBriefCharacterDB`（角色级偏好、属性目标、并列标注、推荐模式与容差）。
- 旧变量：`InspectForEllesmereUIDB` 与 `InspectForEllesmereUICharacterDB`。TOC 同时声明新旧变量，以便游戏读取迁移来源并保留回滚空间。
- 首次加载时，以新表为准，按顶层键将旧表中 **新表缺失** 的值单向复制到新表；新表已有值不会被覆盖。没有旧数据时，新表在变量加载或首次写入时建立。
- 插件不会修改旧表，也不会把新表反向同步到旧表。旧表作为只读迁移来源保留；删除旧表或回滚到旧版前，请先备份 `WTF` 下的 SavedVariables。详细映射见 [品牌迁移说明](docs/REBRAND_QFX_GEARBRIEF.md)。

## 本地化 / Localization

插件文字支持英文、简体中文、繁体中文；俄语设置提供部分翻译，其余语言回退英文。物品名称按 ID 从游戏客户端获取，装备排名与附魔匹配不依赖翻译。自动测试覆盖 11 种客户端语言以及原生/EUI 两种样式。现有统计与检查记录见 [本地化审计](docs/LOCALIZATION_AUDIT.md)。

## 开发与检查 / Development

在仓库根目录执行：

```sh
python -m pip install -r tests/requirements.txt
python tests/run_recommendation_tests.py --lazy-dir GearData --real-data --aggregate
python -m unittest tests/test_trinket_ranking.py
python tools/package_recommendations.py
python tools/verify_packages.py dist/QFXGearBrief_2.3.76.zip dist/QFXGearBrief_Forever_2.3.76.zip
```

- [模块维护指南](docs/ARCHITECTURE.md) 列出了图标、观察清单、提升判断和推荐面板的修改入口与测试。
- `BagSlotAdapters.lua` 负责 NDui、ElvUI、Bagnon、ArkInventory 与 BetterBags 的按钮识别和刷新。新接入的背包应复用 `GearLevels.lua` 的文字绘制和 `RecommendationUpgradeDisplay.lua` 的箭头与刷新逻辑，提升判定由 `RecommendationUpgrades.lua` 统一处理。按钮复用和层级测试见 `tests/upgrade_runtime.lua`。
- `run_recommendation_tests.py` 使用 Lua 5.1 运行时检查全部 Lua 文件语法，并运行旧存档迁移、真实推荐数据、11 种客户端语言、原生/EllesmereUI 样式、背包提升、属性目标与并列显示、设置入口等回归。测试使用模拟客户端 API，不能替代真实客户端检查。
- `tools/package_recommendations.py` 读取 `QFXGearBrief.toc` 版本并校验 `Forever/QFXGearBrief.toc` 版本一致，按 TOC/XML 依赖闭合构建 `dist/QFXGearBrief_<version>.zip`（正式服）与 `dist/QFXGearBrief_Forever_<version>.zip`（无限版），只纳入被加载 Lua 引用的 `texture/` 资源与 `LICENSE`。两个压缩包根目录均为 `QFXGearBrief/`；无限版包内的 `QFXGearBrief/QFXGearBrief.toc` 取自 `Forever/QFXGearBrief.toc`，不会包含第二个 TOC。测试、文档、备份和本地数据工具不进入安装包。
- `tools/verify_packages.py` 校验压缩包只有一个 `QFXGearBrief` 根、根目录 TOC、TOC/XML 引用闭合，并检查发布包不含 Markdown、JSON、Python、PYC、备份、日志、TXT、ZIP、TMP、HAR 等文件。
- 具体打包口径可加 `--tag v2.3.76`：`python tools/package_recommendations.py --tag v2.3.76`，标签必须与 TOC 版本一致。

### 本地离线数据工具与数据包

`tools/local_data/` 是仅本地维护使用的离线工具，整个目录由 `.gitignore` 排除，不随插件包或仓库发布。工具不访问网络，只解析本地提供的页面与索引并生成插件数据；没有任何远端抓取或定时刷新入口。

- Windows 图形入口为 `tools\local_data\collector_gui.bat`，等价命令为 `python -X utf8 tools/local_data/collector_gui.py`。窗口标题为「QFXGearBrief 数据工具」，流程为：解析本地页面 → 生成数据 → 校验并打包 → 可选同步到本地游戏目录 `_retail_/Interface/AddOns/QFXGearBrief`（备份到 `archive/collector_client_sync`）→ 可选提交、推送分支与 tag 触发发布。发布相关勾选项默认关闭；正式发布前检查 `git status`。默认日志写入 `tools/local_data/out/logs/collector_<YYYYMMDD_HHMMSS_ffffff>.log`。
- 本地输入：`tools/local_data/in/auto/*.html`；元数据索引为 `tools/local_data/page_index.json`，仅含 `file / specID / className / specName / mode / category` 六个字段，不含链接；可选清单 `tools/local_data/in/auto/pages_manifest.json` 提供各页面的保留时间 `retainedAt`。构建参考表位于 `tools/local_data/reference/`，缺失时 `itemSources` 为空并给出警告。
- 离线构建入口：`python -X utf8 tools/local_data/ci_build.py --min-pages 300 --report build-report.json`。它解析 `tools/local_data/in/auto/`，把结果构建到 `tools/local_data/out/lazy/GearData/`，与仓库 `GearData/` 比较后部署；`--check-only` 只构建比较、不改目标目录；`--force-deploy`、`--allow-remove` 可按需控制部署。脚本不修改版本、不打标签、不直接发布；页面不足或数据缺失会停止。
- 分步命令（仓库根目录）：

```sh
python -X utf8 tools/local_data/parse_pages.py
python -X utf8 tools/local_data/build_data.py --lazy
python -X utf8 tools/local_data/build_data.py --single --install <AddOnsDir>
python -X utf8 tools/local_data/build_data.py --version 1.0.0
```

- 解析输入与输出可用 `--input-dir`、`--output-dir`、`--page-index`、`--manifest` 覆盖；默认解析到 `out/auto/<stem>.intermediate.json` 与 `parse_summary.json`。中间记录和构建报告不记录来源或链接字段。
- 内置推荐数据按专精和模式分别展开，最多缓存最近使用的 4 个组合。通过 `GetRecommendation` 读取已移出缓存的记录时会重新加载。相同掉落来源共用只读数据，请勿直接修改。
- 懒加载构建输出 `tools/local_data/out/lazy/GearData/{core.lua,sources.lua,spec_*.lua}` 与 `toc_lines.txt`；内置数据目录和 TOC 中的 `GearData\...` 引用保持为 `GearData/`。嵌入数据的全局命名空间为 `QFXGearBriefDataNS`。
- 单文件自包含数据插件为 `QFXGearBriefData`（目录、TOC、Lua 文件与全局名一致），默认输出 `tools/local_data/out/single/QFXGearBriefData/`，对外仍提供 `QFXGearData` 与 `QFXConsumableData` 两个数据 provider；`--single` 可用 `--install <AddOnsDir>` 安装。分体数据包输出到 `tools/local_data/out/addons/QFXGearData/`、`QFXConsumableData/` 及各 `QFXGearData_<spec>_<tag>/`、`QFXConsumableData_<spec>_<tag>/`，整包为 `dist/QFXGearBrief_RecommendationData_<version>.zip`。数据包标题不带 internal test 后缀，manifest 为 `internalTest=false`。主插件内置 `GearData/` 时不要求另装分离数据插件。
- `.gitignore` 排除 `dist/`、`archive/`、`tools/local_data/` 本地工具与输出、本地凭据和历史备份；仓库只保留插件源码、公共测试/打包脚本与 CI 检查/发布流程。发布前不要提交或上传本地数据页面、工具或历史备份。

## 自动检查与发布 / Checks and Releases

- 推送到 `main` 或创建 Pull Request 时，`Check addon` 工作流会安装 `tests/requirements.txt`、运行推荐与界面回归及 `tests/test_trinket_ranking.py`、打包并验证正式服与无限版 ZIP。
- 推送 `v*` 标签，或在 Actions 中手动运行 `Release addon` 并指定已有标签，会触发发布流程：校验标签与 `QFXGearBrief.toc` 版本一致 → 运行测试 → 构建并验证 `dist/QFXGearBrief_<version>.zip` 与 `dist/QFXGearBrief_Forever_<version>.zip` → 生成包含两个 ZIP 的 `dist/SHA256SUMS.txt` → 创建/更新 GitHub Release（标题 `QFX GearBrief <tag>`）。已正式发布的 Release 不会被重复覆盖。配置 CurseForge Token 后，发布流程会分别上传正式服 ZIP（仅 `120107` / 12.1.7）与无限版 ZIP（仅 `16001` / 1.60.1）。
### 维护者本地检查

自动采集器与离线工具共用构建检查。普通采集、打包和客户端同步保持 TOC 版本。仅在明确选择正式发布时递增版本。维护机的 GUI 和发布助手保存在本地，不随插件分发。

- 本机自动采集器默认选择双服，先分别生成数据，再统一回归、构建并验证两个安装包。可用 `--target retail` 或 `--target forever` 单独选择。某一服缺页或生成失败时，仍可处理已完成的版本，但本轮不发布。
- 同步默认按所选版本的安装包核对文件，备份并只写入变更项。无限版勾选“仅更新数据”或使用 `--forever-data-only` 时，若运行模块与安装包不一致，请先取消该选项进行整包同步。`--no-sync` 跳过游戏目录，`--no-release` 关闭发布。
- 无限版按各职业装备记录、来源物品与来源条目对照上次数据。任一项减少超过 10% 时停止覆盖，请检查页面完整性和统计周期。工具同时检查简繁中文来源、专精按需解码和缓存淘汰。
- 仅在明确选择发布时统一递增两份 TOC 的版本和日期，并再次验证最终安装包。提交前失败且暂存区未变时恢复原版本。已有提交或远端结果不明时先核实发布状态，避免重复推送。
- 使用现有采集页面检查完整性并比对数据，运行 `python -X utf8 tools/local_archon/ci_build.py --check-only`。该命令会刷新中间产物，保留项目中的 `GearData/`。
- 在维护机运行 `python -X utf8 tools/local_archon/release_local.py --check`，核对仓库、主分支和暂存区，在临时目录测试待发布文件并校验正式服与无限版 ZIP。此操作不提交、不打标签、不推送。
- 正式发布时，采集器检查 `origin` 是否指向 [QFXGearBrief](https://github.com/zhufei1000/QFXGearBrief)，要求本地与远端 `main` 一致、暂存区为空且目标标签不存在。校验成功后同时推送主分支和新标签，并核对 Actions、Release 附件与 CurseForge 上传步骤。
- 如果推送后报告失败，先查看 [发布记录](https://github.com/zhufei1000/QFXGearBrief/actions/workflows/release.yml)。对已推送的标签重跑原任务，避免重复升版本。工作流会下载已发布的正式服与无限版 ZIP、核对 SHA256，并将两个 ZIP 分别上传至 CurseForge。

### CurseForge 自动上传（可选）

1. 在 CurseForge 账号的 [API Tokens](https://legacy.curseforge.com/account/api-tokens) 页面生成上传 Token。
2. 在 GitHub 仓库 Settings → Secrets and variables → Actions 添加 secret `CF_API_TOKEN`。
3. 配置后，发布流程会把 GitHub Release 说明作为 Markdown changelog，分别上传同版本正式服 ZIP（`QFXGearBrief_<version>.zip`）与无限版 ZIP（`QFXGearBrief_Forever_<version>.zip`）到 CurseForge 项目 `1735274`。游戏版本分别从两个 TOC 的 `## Interface` 行解析：正式服仅 `120107`（12.1.7），无限版仅 `16001`（1.60.1），不再声明旧版本。未配置 Token 时自动跳过上传；同文件已存在时跳过，重跑不会重复上传。
4. 可手动运行 [Verify CurseForge upload](https://github.com/zhufei1000/QFXGearBrief/actions/workflows/cf-verify.yml) 做 dry-run：验证 Token、两个 ZIP、游戏版本匹配与重复文件状态，不上传文件。

本地也可先做 dry-run（未设置 `CF_API_TOKEN` 时跳过在线版本查询，只打印待上传元数据）：

```sh
python tools/upload_curseforge.py --project-id 1735274 --zip dist/QFXGearBrief_2.3.76.zip --tag v2.3.76 --edition retail --dry-run
python tools/upload_curseforge.py --project-id 1735274 --zip dist/QFXGearBrief_Forever_2.3.76.zip --tag v2.3.76 --edition forever --dry-run
```

CurseForge 项目标题、简介与详情文案保存在维护者本地、不随仓库发布的 `docs/cf_backup/` 目录；公开品牌素材见 [品牌素材目录](docs/media/qfx-gearbrief/)。项目现使用新标题与简介，英文版加中文版的合并详情、5 张新图库图与最终版图标；分类为 `Addons` 类，主分类 `Tooltip`、附加分类 `Bags & Inventory`，已移除 `Unit Frames` 与 `Miscellaneous`。新项目地址为 [QFX GearBrief](https://www.curseforge.com/wow/addons/qfx-gearbrief)，旧地址会重定向至此。

## 署名与许可 / Attribution and License

[MIT](LICENSE)。由 QFX（群飞轩）维护。基于星野緣·羅寧的原版 Inspect for EllesmereUI（MIT 许可）开发，并包含基于 TinyInspect 与 TinyInspect-Remake 的代码；原始版权与许可声明继续保留在 [LICENSE](LICENSE) 中。

Maintained by QFX (群飞轩). Based on the original Inspect for EllesmereUI by 星野緣·羅寧 (MIT); also includes code based on TinyInspect and TinyInspect-Remake. See the retained attribution in [LICENSE](LICENSE). Not affiliated with or endorsed by Blizzard Entertainment, EllesmereUI or Baganator.
