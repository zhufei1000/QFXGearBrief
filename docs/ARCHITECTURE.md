# QFX GearBrief 模块维护指南

## 双客户端加载

`QFXGearBrief.toc` 是唯一加载清单。共享模块只列一次，正式服专用文件加上 `[AllowLoadGameType standard]`，无限版专用文件加上 `[AllowLoadGameType camelot]`。新增共享模块时同步更新 `tests/run_recommendation_tests.py` 的共享列表。

正式服使用 `GearData/` 和 `RecommendationUpgrades.lua`。无限版在 `Options.lua` 后加载 `Forever/Profile.lua`，由 `Forever/Upgrades.lua` 提供提升判断。两端在加载各自的判断模块后共用背包适配和箭头绘制。

## 修改入口

| 要调整的内容 | 负责文件 | 验证入口 |
| --- | --- | --- |
| 图标尺寸、锚点偏移、装等与部位文字显隐 | `GearIcons.lua` | `gear_levels_runtime.lua`、`audit_runtime.lua` |
| 各场景字号和锚点设置 | `DisplayStyles.lua`、`ManagerBridge.lua` | `settings_entry_runtime.lua` |
| 装等和部位文字样式、角色附魔、宝石、升级进度 | `GearIconLayout.lua` | `gear_levels_runtime.lua` |
| 物品缓存、图标状态、按钮复用、战斗及设置刷新 | `GearLevels.lua` | `gear_levels_runtime.lua` |
| 普通物品按钮、ALT 换装、公会新闻 | `ItemLevel.lua` | `audit_runtime.lua` |
| 角色装备耐久百分比 | `GearDurability.lua` | `audit_runtime.lua` |
| 清单部位顺序、装备名称、轨道颜色、套装统计 | `InspectItems.lua` | `inspect_display_runtime.lua` |
| 角色及观察清单窗口、行复用、显示事件 | `InspectUnit.lua` | `inspect_display_runtime.lua` |
| 推荐面板控件创建、输入框与布局 | `RecommendationPanel.lua` | `recommendation_runtime.lua` |
| 推荐面板按区域刷新、切换角色或模式 | `RecommendationPanelRefresh.lua` | `recommendation_runtime.lua` |
| 链接解析、物品等级推算、属性与物品缓存 | `RecommendationUpgradeItems.lua` | `upgrade_runtime.lua` |
| 角色装备快照、属性权重、评分阈值 | `RecommendationUpgradeScoring.lua` | `upgrade_runtime.lua` |
| 可用性、套装、戒指和武器组合、提升结论 | `RecommendationUpgrades.lua` | `upgrade_runtime.lua` |
| NDui、ElvUI、Bagnon、ArkInventory、BetterBags 按钮接入 | `BagSlotAdapters.lua` | `upgrade_runtime.lua` |
| 暴雪、EllesmereUI、Baganator 接入，箭头层级和物品提示 | `RecommendationUpgradeDisplay.lua` | `upgrade_runtime.lua` |

## 状态和刷新

- 图标入口为 `ns.PaintGearLevel`。物品数据按完整链接共享，按钮状态按按钮保存。复用按钮、更换父框架和清空格子时，应同步清理旧文字和箭头。角色和观察面板不新增部位文字。
- 背包适配只识别按钮和物品链接。箭头和阴影使用独立子框架，每次显示都检查其层级高于文字框架。新增适配时在 `tests/upgrade_runtime.lua` 覆盖更换物品、空槽、层级改变和脱战恢复。
- `R:IsGearUpgrade` 是背包和物品提示共用的判断入口。`R:InvalidateGearUpgrades()` 使旧角色快照及比较结果失效，保留物品解析数据。传入 `true` 会同时清空提升模块的物品缓存。图标侧共享缓存由 `GearLevels.lua` 管理。
- `GearItemCache.lua` 为图标和提升判断分别提供上限为 512 个完整链接的先进先出缓存。更新同一链接时复用原位置，避免重复占位。`ITEM_CHANGED` 会使重新下发的同一链接失效。
- `BAG_UPDATE` 记录变化的背包编号，`BAG_UPDATE_DELAYED` 合并编号。显示层按按钮比较背包、格子、完整链接和文字父框架。缺少编号时核对所有可见格子。装备、专精等变化优先于同批的局部更新。宿主已经处理过的相同链接可跳过重复绘制。
- 正式服按需建立背包物品位置表。武器搭配、空装备栏和套装转化按部位关联，主副手共享同一组。变化格子的旧物品和新物品都会使各自组的旧结论失效。物品信息无法确认时重新检查全部关联组。无限版的物品判断独立于其他背包格子。
- ArkInventory 按背包保存按钮弱引用。窗口、映射、容量发生变化或按钮未全部创建时，重新查找对应按钮。布局稳定且没有跨包比较时，仅访问变化背包内的按钮。
- 换装按装备栏更新评分。两枚戒指、两个饰品和主副手分别共用一组。正式服在套装或唯一类别改变时，也检查曾使用相应规则的部位。背包箭头、搜索和提示共用部位更新记录。战斗中暂存变化部位，脱战后读取最终装备。专精变化或无法确定部位时全量更新。
- 进战隐藏提升标记并使按钮显示状态过期。脱战时重新核对可见格子，恢复文字和箭头，保留仍有效的评分。背包关闭时延后显示，物品链接、关联部位或天赋发生变化时按对应规则重新判断。
- 八种背包的提升箭头和 Baganator 升级搜索按完整链接共用最多 512 条已确认结果。依赖其他物品的结果须校验部位组，未加载完的物品不写入缓存。换装、专精变化和物品信息变动会清空背包评分缓存。
- 部位名称的字号、颜色和描边由 `GearIconLayout.StyleSlot` 统一排版，描边读 `DisplayStyles.SlotOutline()`（无、细 `OUTLINE`、粗 `THICKOUTLINE`）；`SLOT_TEXT_OUTLINE_CHANGED` 只对已注册的 `slotLabels` 原地 `SetFont`，不重扫物品，装等数字的线条由 `StyleLevel` 独立保留 `OUTLINE`。
- 设置窗口的调色板复用暴雪 `ColorPickerFrame` 的色轮、明度和十六进制输入；`SettingsWindow.lua` 负责在打开前抬高其层级、去掉暴雪外框并换成 QFX 皮肤，再把弹窗锚定在点击的色块左侧。修改色块回调时保留原有的 `SetupColorPickerAndShow` 参数和取消恢复语义。
- 推荐面板按需创建。`R:RequestRefresh` 合并刷新请求，`R:Refresh` 更新已创建的控件。更换角色、专精或模式时检查整页与局部刷新结果是否一致。

## 本地验证

在仓库根目录运行下列命令。测试读取实际 TOC 检查模块加载次序，并使用 Lua 5.1 模拟客户端。

```sh
python tests/run_recommendation_tests.py --lazy-dir GearData --real-data --aggregate
```

`tests/bag_benchmark.lua` 由提升回归用例调用，测量缓存预热后 120 个链接、100 次纯背包变动的判断开销。测试替换了显示调度器，按 API 调用次数和判断结果断言。CPU 时间和 Lua 堆读数仅供同环境对照。另由 `tests/gear_levels_runtime.lua` 统计 100 个按钮轮换 10 次时的物品查询和文字写入。

`tests/bag_display_benchmark.lua` 通过 `BagSlots.Refresh()` 刷新 120 个模拟 BetterBags 格子，分别运行 100 轮可见和父窗口隐藏场景。隐藏时应跳过文字绘制和提升判断。重新显示、按钮复用以及 Bagnon 脱战恢复由提升回归用例单独检查。

`tests/bag_visibility_runtime.lua` 在正式服和无限版分别模拟原生背包、Bagnon、NDui、ElvUI。四个 30 格背包连续进行 100 次单格替换，检查链接读取、绘制和评分调用次数，并覆盖跨包移动、消耗品、宿主回调去重和全量刷新优先级。关闭窗口和隐藏父窗口时各刷新 100 轮，检查无物品读取、文字绘制和提升判断。重开时检查当前物品、复用按钮和箭头层级。

客户端复查时先重新启动游戏。检查角色与观察清单、切换推荐模式，再对照背包和物品提示的提升结论。关闭背包装等后单独显示部位文字，确认箭头仍在文字上方。
