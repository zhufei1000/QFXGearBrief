"""Execute addon contracts and syntax using the client's Lua 5.1 language version."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import os
import argparse
import sys

ROOT=Path(__file__).resolve().parents[1]


sys.path.insert(0, str(ROOT/"tools"))
from package_recommendations import TOC, toc_entries


def client_runtime(forever=False):
    runtime = LuaRuntime(unpack_returned_tuples=True)
    runtime.execute("""
        WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC = 1, 2
        WOW_PROJECT_WRATH_CLASSIC, WOW_PROJECT_CAMELOT = 11, 18
    """)
    g = runtime.globals()
    g.WOW_PROJECT_ID = g.WOW_PROJECT_CAMELOT if forever else g.WOW_PROJECT_MAINLINE
    g.TEST_FOREVER = forever
    return runtime


# Public identity and compatibility contract for the QFX GearBrief rename.
toc_text=TOC.read_text(encoding="utf-8-sig")
assert "## Title: QFX GearBrief" in toc_text

# Individual Lua fixtures load subsets. Check actual client order separately.
retail_files = list(toc_entries(TOC, "standard"))
forever_files = list(toc_entries(TOC, "camelot"))
shared = set(retail_files) & set(forever_files)
assert shared == set("""
    libs/lib.xml locales/locales.xml Compatibility.lua EllesmereSkin.lua libs/QFXWidgets.lua
    DisplayStyles.lua Options.lua GearItemCache.lua GearIcons.lua GearDurability.lua GearIconLayout.lua
    GearLevels.lua InspectFonts.lua InspectItems.lua InspectUnit.lua InspectUnitGemAndEnchant.lua
    RecommendationLocale.lua BagSlotAdapters.lua RecommendationUpgradeDisplay.lua ManagerBridge.lua
    SettingsWindow.lua
""".split()), "Check shared versus client-specific modules"
assert not any(name.startswith("Forever/") for name in retail_files)
assert all(name in shared or name.startswith("Forever/") for name in forever_files)
assert not (ROOT/"Forever"/TOC.name).exists()
assert len(forever_files) == len(set(forever_files))
for chain in (
    ("Options.lua", "Forever/Profile.lua", "GearItemCache.lua"),
    ("InspectItems.lua", "Forever/SetSummary.lua", "InspectUnit.lua"),
    ("Forever/BuildLoader.lua", "Forever/Builds.lua", "Forever/ItemSources.lua", "Forever/RaidBuilds.lua"),
    ("RecommendationLocale.lua", "Forever/Upgrades.lua", "BagSlotAdapters.lua",
     "RecommendationUpgradeDisplay.lua", "Forever/Panels.lua", "ManagerBridge.lua", "SettingsWindow.lua"),
):
    positions = [forever_files.index(name) for name in chain]
    assert positions == sorted(positions), f"Out of order Forever entries: {chain}"
modules = [name for name in retail_files if name.endswith(".lua")]
for path in ROOT.glob("*.lua"):
    assert modules.count(path.name) == 1, f"Expected one TOC entry for {path.name}"
for chain in (
    ("GearItemCache", "GearLevels"),
    ("GearItemCache", "RecommendationUpgradeItems"),
    ("DisplayStyles", "Options", "ItemLevel"),
    ("GearIcons", "ItemLevel"),
    ("GearIcons", "GearDurability"),
    ("GearIcons", "GearIconLayout", "GearLevels"),
    ("DisplayStyles", "GearIconLayout"),
    ("InspectCore", "GearIconLayout"),
    ("InspectItems", "InspectUnit"),
    ("RecommendationCore", "RecommendationPanel", "RecommendationPanelRefresh"),
    ("RecommendationCore", "RecommendationUpgradeItems"),
    ("RecommendationUpgradeData", "RecommendationUpgradeItems", "RecommendationUpgradeScoring",
     "RecommendationUpgrades", "RecommendationUpgradeDisplay"),
    ("RecommendationCompat", "BagSlotAdapters", "RecommendationUpgradeDisplay"),
):
    positions = [modules.index(name + ".lua") for name in chain]
    assert positions == sorted(positions), f"Out of order TOC entries: {chain}"
print("PASS root module coverage and TOC load order", flush=True)
assert not (ROOT/"InspectForEllesmereUI.toc").exists(), "legacy TOC name must not remain in the package root"
for variable in ("QFXGearBriefDB", "InspectForEllesmereUIDB", "QFXGearBriefCharacterDB", "InspectForEllesmereUICharacterDB"):
    assert variable in toc_text, f"missing SavedVariables declaration: {variable}"
options_text=(ROOT/"Options.lua").read_text(encoding="utf-8-sig")
for command in ('"/gearbrief"', '"/qfxgearbrief"', '"/ifeui"', '"/inspectforellesmereui"'):
    assert command in options_text, f"missing slash command declaration: {command}"
manager_text=(ROOT/"ManagerBridge.lua").read_text(encoding="utf-8-sig")
for symbol in ("QFXGearBriefManagerAPI", "InspectForEllesmereUIManagerAPI", '"QFXGearBrief"', '"InspectForEllesmereUI"'):
    assert symbol in manager_text, f"missing manager compatibility contract: {symbol}"

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("--database-dir",type=Path,help="Generated synthetic addon directory for end-to-end loading")
parser.add_argument("--real-data",action="store_true",help="Validate an internal real-data package, allowing partial coverage")
parser.add_argument("--aggregate",action="store_true",help="Validate an aggregate package (large sampleCount, no mock notice)")
parser.add_argument("--single-file",type=Path,help="Validate a self-contained data file (loads for both APIs)")
parser.add_argument("--lazy-dir",type=Path,help="Validate a lazy GearData directory (core+sources+spec files)")
args=parser.parse_args()
os.chdir(ROOT)
paths=list(ROOT.rglob("*.lua"))
if args.database_dir:paths.extend(args.database_dir.rglob("*.lua"))
if args.single_file:paths.append(args.single_file)
if args.lazy_dir:paths.extend(args.lazy_dir.rglob("*.lua"))
for path in paths:
    if any(x in path.parts for x in ("archive","dist",".git")):continue
    runtime=LuaRuntime(unpack_returned_tuples=True)
    check=runtime.eval("function(text,name) local f,e=loadstring(text,name); if not f then error(e) end end")
    check(path.read_text(encoding="utf-8-sig"),str(path))
print("All workspace Lua files parse under Lua 5.1")
for locale in ("zhCN", "zhTW", "enUS", "ruRU"):
    for ranged in (True, False):
        forever = client_runtime(forever=True)
        forever.globals().TEST_RANGED = ranged
        forever.globals().TEST_TOC = forever.table_from(forever_files)
        forever.eval('assert(loadfile("tests/inspect_display_runtime.lua"))')(locale, False)
migration_runtime=client_runtime()
migration_runtime.eval('assert(loadfile("tests/migration_runtime.lua"))')()
data_runtime=client_runtime()
# Test the pending data before deployment, including its loader and eviction policy.
data_dir = args.lazy_dir or ROOT/"GearData"
data_runtime.globals().TEST_DATA_MODULES=data_runtime.table_from([p.name for p in sorted(data_dir.glob("spec_*.lua"))])
data_runtime.globals().TEST_DATA_FILE=lambda name: (data_dir/name).read_text(encoding="utf-8-sig")
data_runtime.eval('assert(loadfile("tests/data_loading_runtime.lua"))')()
client_runtime().eval('assert(loadfile("tests/upgrade_runtime.lua"))')()
for forever_client in (False, True):
    for host in ("Native", "Bagnon", "NDui", "ElvUI", "ArkInventory", "Baganator"):
        client_runtime(forever_client).eval('assert(loadfile("tests/bag_visibility_runtime.lua"))')(host)
for locale in ("enUS","zhCN","zhTW","ruRU","deDE","frFR","esES","esMX","koKR","itIT","ptBR"):
    client_runtime().eval('assert(loadfile("tests/gear_levels_runtime.lua"))')(locale)
    entry_runtime=client_runtime()
    entry_run=entry_runtime.eval('assert(loadfile("tests/settings_entry_runtime.lua"))')
    entry_run(locale)
    stats_runtime=client_runtime()
    stats_runtime.eval('assert(loadfile("tests/audit_runtime.lua"))')(locale)
    for skin in (False,True):
        runtime=client_runtime()
        if args.database_dir:
            runtime.globals().TEST_REAL_DATA=args.real_data
            runtime.globals().TEST_AGGREGATE_DATA=args.aggregate
            def read_addon(addon):
                filename="Core.lua" if addon in ("QFXGearData","QFXConsumableData") else "Data.lua"
                return (args.database_dir/addon/filename).read_text(encoding="utf-8-sig")
            runtime.globals().TEST_READ_ADDON=read_addon
        if args.single_file:
            runtime.globals().TEST_REAL_DATA=args.real_data
            runtime.globals().TEST_AGGREGATE_DATA=args.aggregate
            source=args.single_file.read_text(encoding="utf-8-sig")
            def read_single(addon):
                return source
            runtime.globals().TEST_READ_ADDON=read_single
        if args.lazy_dir:
            runtime.globals().TEST_REAL_DATA=args.real_data
            runtime.globals().TEST_AGGREGATE_DATA=args.aggregate
            combined="\n".join(p.read_text(encoding="utf-8-sig") for p in sorted(args.lazy_dir.glob("*.lua")))
            calls=[0]
            def read_lazy(addon):
                calls[0]+=1
                return combined if calls[0]==1 else ""
            runtime.globals().TEST_READ_ADDON=read_lazy
        run=runtime.eval('assert(loadfile("tests/recommendation_runtime.lua"))')
        run(locale,skin)
        for green_state in (False,True) if locale in ("zhCN","zhTW") else (False,):
            display_runtime=client_runtime()
            display_runtime.globals().TEST_GREEN_STATE=green_state
            display_run=display_runtime.eval('assert(loadfile("tests/inspect_display_runtime.lua"))')
            display_run(locale,skin)
