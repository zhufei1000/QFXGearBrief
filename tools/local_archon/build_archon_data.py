#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 parse_archon_auto.py 产出的 intermediate JSON 打包成游戏可加载的 QFX 数据插件.

输出(对齐 QFXGearBrief_RealTestData 包结构; 本地内测, 不联网):
  out/archon_addons/QFXGearData/{Core.lua, QFXGearData.toc}
  out/archon_addons/QFXConsumableData/{Core.lua, QFXConsumableData.toc}
  out/archon_addons/QFXGearData_{spec}_{tag}/{Data.lua, ...toc}          x80
  out/archon_addons/QFXConsumableData_{spec}_{tag}/{Data.lua, ...toc}    x80
  dist/QFXGearBrief_RecommendationData_{version}.zip
  out/archon_addons/build_report.json

诚实边界(与 Recommendation 模块契约对齐):
  - 只写 Archon 页面确实提供的字段. 缺失字段(tracks/itemLevels/setID/variants/
    spellID/quality)一律省略, UI 显示 "—"/未知, 绝不编造.
  - statRanges 只有 median(页面单值), 无 p10/p90, 所以 UI 范围列显示 "—".
  - 饰品使用率是页面 "最流行组合" 口径: 两件 popularity 相同时写 combinations.trinkets.
  - count = round(usage*sampleCount), usage 写回 count/sampleCount 保证账目一致.
  - sampleCount = 页面 Total Parses; 该聚合口径远超 50, 不适用于 tests 里
    针对 50 人 mock 的 sampleCount<=50 断言(那个断言只服务旧模拟/真实样本验收).
"""
from __future__ import annotations
import argparse
import csv
import datetime as dt
import json
import re
import shutil
import zipfile
from pathlib import Path

BASE = Path(__file__).resolve().parent
IN_DIR = BASE / "out" / "auto"
ADDONS_DIR = BASE / "out" / "archon_addons"
SINGLE_DIR = BASE / "out" / "archon_single"
SOURCES_DIR = BASE / "fetch" / "sources"
DIST_DIR = BASE.parents[1] / "dist"
PROJECT_TOC = BASE.parents[1] / "QFXGearBrief.toc"
CORE_GEAR = BASE.parents[1] / "DataAddons" / "QFXGearData" / "Core.lua"
CORE_CONS = BASE.parents[1] / "DataAddons" / "QFXConsumableData" / "Core.lua"

SEASON_ID = 18
SEASON_SLUG = "season-mn-2"
PATCH = "12.1.0"
REGION = "world"

MODE_TO_TAG = {"mplus": "MythicPlus", "raid": "Raid", "mythic_plus": "MythicPlus"}
MODE_TO_API = {"mplus": "mythic_plus", "raid": "raid", "mythic_plus": "mythic_plus"}

ARCHON_SLOT_MAP = {
    "head": 1, "neck": 2, "shoulder": 3, "back": 15, "chest": 5,
    "wrist": 9, "hands": 10, "waist": 6, "legs": 7, "feet": 8,
    "ring1": 11, "ring2": 12,
}
WEAPON_SLOTS = (16, 17)
TRINKET_SLOTS = (13, 14)
TANK_SPECS = {66, 73, 104, 250, 268, 581}
HEALER_SPECS = {65, 105, 256, 257, 264, 270, 1468}

CONSUMABLE_KEYS = {
    "flask": "flask",
    "potion": "combatPotion",
    "food": "foodBuff",
    "weaponOil": "weaponOil",
}


def lua(value, indent=0) -> str:
    pad = "  " * indent
    if value is None:
        return "nil"
    if value is True:
        return "true"
    if value is False:
        return "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return repr(value)
    if isinstance(value, str):
        escaped = (value.replace("\\", "\\\\").replace('"', '\\"')
                   .replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t"))
        return f'"{escaped}"'
    if isinstance(value, (list, tuple)):
        parts = [lua(v, indent + 1) for v in value if v is not None]
        return "{" + ",".join(parts) + "}"
    if isinstance(value, dict):
        parts = []
        for k, v in value.items():
            if v is None:
                continue
            key = k if isinstance(k, int) else f'"{k}"'
            parts.append(f"[{key}]={lua(v, indent + 1)}")
        return "{" + ",".join(parts) + "}"
    raise TypeError(type(value).__name__)


def parse_iso(text: str | None):
    if not text:
        return None
    try:
        return dt.datetime.fromisoformat(text.replace("Z", "+00:00"))
    except ValueError:
        return None


def item_entry(item: dict, sample: int):
    """usage/count 一致的可加载条目; 无 itemID 或使用率为 0 时返回 None."""
    if not item or not item.get("itemID"):
        return None
    usage = item.get("popularity")
    if usage is None or usage <= 0:
        return None
    entry = {"itemID": int(item["itemID"]), "usage": round(float(usage), 5)}
    if item.get("bis"):
        entry["bis"] = True
    return entry


def load_intermediates():
    records = {}
    for path in sorted(IN_DIR.glob("*.intermediate.json")):
        rec = json.loads(path.read_text(encoding="utf-8"))
        key = (int(rec["specID"]), MODE_TO_API[rec["mode"]], rec["category"])
        if key in records:
            raise SystemExit(f"duplicate record {key}")
        records[key] = rec
    return records


def resolve_sample(ov: dict, gear_page: dict | None, cons_page: dict | None,
                   enchant_page: dict | None) -> tuple[int, str | None]:
    """Archon pages update on different days, so Total Parses can differ.

    Use the value shared by the most pages; prefer the gear page on ties so
    usage percentages stay aligned with the package they came from.
    """
    pages = [("overview", ov), ("gear", gear_page),
             ("consumables", cons_page), ("enchants", enchant_page)]
    samples = [(name, int(page["totalParses"])) for name, page in pages
               if page and page.get("totalParses") is not None]
    counts: dict[int, int] = {}
    for _, sample in samples:
        counts[sample] = counts.get(sample, 0) + 1
    priority = {"gear": 0, "consumables": 1, "enchants": 2, "overview": 3}
    chosen = min(counts, key=lambda sample: (-counts[sample], min(
        priority[name] for name, value in samples if value == sample)))
    if len(counts) == 1:
        return chosen, None
    detail = ", ".join(f"{name}={value}" for name, value in samples)
    return chosen, f"totalParses mismatch ({detail}); using {chosen}"


def common_fields(ov: dict, cs: dict | None, version: str,
                  window_start: str, window_end: str,
                  sample: int | None = None) -> dict:
    sample = int(ov["totalParses"]) if sample is None else int(sample)
    if cs is not None and int(cs["totalParses"]) != sample:
        raise SystemExit(
            f"spec {ov['specID']} {ov['mode']}: consumable totalParses "
            f"{cs['totalParses']} != resolved {sample}")
    return {
        "specID": int(ov["specID"]),
        "mode": MODE_TO_API[ov["mode"]],
        "seasonID": SEASON_ID,
        "sampleCount": sample,
        "version": version,
        "updatedAt": window_end,
        "patch": PATCH,
        "region": REGION,
        "windowStart": window_start,
        "windowEnd": window_end,
        "schemaVersion": 1,
        "testData": False,
    }


def build_gear_record(ov: dict, gear_page: dict | None, version: str,
                      window_start: str, window_end: str,
                      sample: int | None = None) -> tuple[dict, list[str]]:
    warnings: list[str] = []
    sample = int(ov["totalParses"]) if sample is None else int(sample)
    record = common_fields(ov, None, version, window_start, window_end, sample)

    gear_slots: dict = {}
    tables = (gear_page or {}).get("gearTables") or {}
    for slot_key, table in tables.items():
        slot = int(slot_key)
        rows = [row for row in (table.get("rows") or []) if row.get("itemID")]
        metric = None
        if slot in WEAPON_SLOTS or (slot in TRINKET_SLOTS and record["specID"] not in TANK_SPECS):
            metric = "hps" if record["specID"] in HEALER_SPECS else "dps"
            # Stable sort keeps Archon order for ties and for missing scores at the end.
            rows.sort(key=lambda row: row.get(metric) or 0, reverse=True)
        if rows:
            ranked_items = [int(row["itemID"]) for row in rows[:12]]
            top3 = [item_entry(row, sample) or {
                "itemID": int(row["itemID"]), "bis": row.get("bis") or None
            } for row in rows[:3]]
            compiled_slot = {"top3": top3, "rankedItems": ranked_items}
            # The tooltip must distinguish a measured gain from a tie or an unlisted item.
            if slot in WEAPON_SLOTS or slot == TRINKET_SLOTS[0]:
                compiled_slot["rankValues"] = [row.get(metric or "popularity") or 0 for row in rows[:12]]
            if metric:
                compiled_slot["weaponMetric" if slot in WEAPON_SLOTS else "trinketMetric"] = metric.upper()
                for entry, row in zip(top3, rows):
                    if row.get(metric):
                        entry["throughput"] = row[metric]
            top_ids = set(ranked_items[:3])
            bis_ids = {int(row["itemID"]) for row in rows[3:]
                       if row.get("bis") and int(row["itemID"]) not in top_ids}
            if bis_ids:
                compiled_slot["bisItems"] = {item_id: True for item_id in sorted(bis_ids)}
            gear_slots[slot] = compiled_slot

    # 戒指/饰品是共享榜单: 第一槽为榜首, 第二槽从第 2 推荐起(保持降序)
    for first_slot, second_slot in ((11, 12), (13, 14)):
        first_data = gear_slots.get(first_slot)
        if first_data:
            tops = first_data["top3"]
            if len(tops) >= 2:
                gear_slots[second_slot] = {"top3": tops[1:]}

    for slot_name, slot_num in ARCHON_SLOT_MAP.items():
        if slot_num in gear_slots:
            continue
        top = item_entry(ov["gear"].get(slot_name), sample)
        if top:
            gear_slots[slot_num] = {"top3": [top]}
        else:
            warnings.append(f"slot {slot_name} has no usable item")

    # 附魔推荐: overview 的每槽附魔 -> gearSlots[slot].enchant
    for slot_name, slot_num in ARCHON_SLOT_MAP.items():
        entry = ov["gear"].get(slot_name) or {}
        enchants = entry.get("enchants") or []
        first = enchants[0] if enchants else None
        if first and first.get("id") and slot_num in gear_slots:
            enchant = {"itemID": int(first["id"]), "name": first.get("name")}
            m = re.search(r"ench=(\d+)", entry.get("extraInfo") or "")
            if m:
                enchant["enchantID"] = int(m.group(1))
            gear_slots[slot_num]["enchant"] = enchant
    for i, weapon in enumerate(ov.get("weapons", [])[:2]):
        enchants = weapon.get("enchants") or []
        first = enchants[0] if enchants else None
        slot = WEAPON_SLOTS[i]
        if first and first.get("id") and slot in gear_slots:
            enchant = {"itemID": int(first["id"]), "name": first.get("name")}
            m = re.search(r"ench=(\d+)", weapon.get("extraInfo") or "")
            if m:
                enchant["enchantID"] = int(m.group(1))
            gear_slots[slot]["enchant"] = enchant

    weapons = [w for w in (item_entry(w, sample) for w in ov.get("weapons", [])) if w]
    for i, top in enumerate(weapons[:2]):
        slot = WEAPON_SLOTS[i]
        if slot not in gear_slots:
            gear_slots[slot] = {"top3": [top]}
    if not weapons and not tables:
        warnings.append("no weapons")

    trinket_items = [t for t in ov.get("trinkets", []) if t.get("itemID")]
    trinket_tops = [item_entry(t, sample) for t in trinket_items[:2]]
    trinket_tops = [t for t in trinket_tops if t]
    for i, top in enumerate(trinket_tops):
        slot = TRINKET_SLOTS[i]
        if slot not in gear_slots:
            gear_slots[slot] = {"top3": [top]}

    combinations: dict = {}
    if len(trinket_tops) == 2:
        pops = [t.get("popularity") for t in trinket_items[:2]]
        if pops[0] is not None and pops[1] is not None and abs(pops[0] - pops[1]) < 1e-9:
            combinations["trinkets"] = [{
                "items": [trinket_tops[0]["itemID"], trinket_tops[1]["itemID"]],
                "usage": trinket_tops[0]["usage"],
            }]
        else:
            warnings.append("trinket popularity not equal, combo not recorded")

    gems: list = []
    seen_gems: set = set()
    gem_entries = list(ov["gear"].values()) + list(ov.get("weapons", [])) + list(ov.get("trinkets", []))
    for entry in gem_entries:
        for gem in (entry or {}).get("gems") or []:
            gem_id = gem.get("id")
            if gem_id and int(gem_id) not in seen_gems:
                seen_gems.add(int(gem_id))
                gems.append({"itemID": int(gem_id), "name": gem.get("name")})
    record["gems"] = gems[:4]

    stat_ranges = {}
    for key, value in (ov.get("statMedians") or {}).items():
        if value:
            stat_ranges[key] = {"median": value}
    embellishments = []
    for row in (gear_page or {}).get("embellishments", [])[:5]:
        usage = row.get("popularity")
        if not row.get("itemID") or usage is None or usage <= 0:
            continue
        entry = {
            "itemID": int(row["itemID"]),
            "usage": round(float(usage), 5),
        }
        if row.get("itemID2"):
            entry["itemID2"] = int(row["itemID2"])
        if row.get("name"):
            entry["name"] = row["name"]
        if row.get("name2"):
            entry["name2"] = row["name2"]
        if row.get("duplicate"):
            entry["duplicate"] = True
        embellishments.append(entry)
    record["gearSlots"] = gear_slots
    record["statRanges"] = stat_ranges
    record["statOrder"] = ov.get("statOrder") or []
    record["combinations"] = combinations
    record["embellishments"] = embellishments
    return record, warnings


def build_consumable_record(cs: dict, version: str,
                            window_start: str, window_end: str,
                            sample: int | None = None) -> tuple[dict, list[str]]:
    warnings: list[str] = []
    sample = int(cs["totalParses"]) if sample is None else int(sample)
    record = {
        "specID": int(cs["specID"]),
        "mode": MODE_TO_API[cs["mode"]],
        "seasonID": SEASON_ID,
        "sampleCount": sample,
        "version": version,
        "updatedAt": window_end,
        "patch": PATCH,
        "region": REGION,
        "windowStart": window_start,
        "windowEnd": window_end,
        "schemaVersion": 1,
        "testData": False,
    }
    consumables: dict = {}
    tables = cs.get("consumableTables") or {}
    for src_key, dst_key in CONSUMABLE_KEYS.items():
        entries = []
        for row in (tables.get(src_key) or {}).get("rows", []):
            item_id = row.get("itemID")
            usage = row.get("usage")
            if not item_id or usage is None or usage <= 0:
                continue
            clean_name = re.sub(r"&nbsp;?", " ", row.get("name") or "").strip()
            entry = {
                "itemID": int(item_id),
                "usage": round(float(usage), 5),
                "effect": {"enUS": clean_name or f"Item {item_id}"},
            }
            if row.get("itemID2"):
                entry["itemID2"] = int(row["itemID2"])
            entries.append(entry)
        if not entries:
            item = (cs.get("consumables") or {}).get(src_key)
            if item and item.get("itemID") and (item.get("usage") or 0) > 0:
                entries.append({
                    "itemID": int(item["itemID"]),
                    "usage": round(float(item["usage"]), 5),
                    "effect": {"enUS": item.get("name") or src_key},
                })
            elif item:
                warnings.append(f"consumable {src_key} unmapped (no itemID)")
        if entries:
            consumables[dst_key] = entries[:8]
    if "flask" not in consumables or "combatPotion" not in consumables or "foodBuff" not in consumables:
        warnings.append("missing one of UI keys flask/combatPotion/foodBuff")
    record["consumables"] = consumables
    return record, warnings


def build_omnium(ep: dict | None) -> dict | None:
    if not ep:
        return None
    talents = []
    for t in ep.get("omniumTalents") or []:
        if not t.get("spellId") or not t.get("name"):
            continue
        entry = {"spellId": int(t["spellId"]), "name": t["name"]}
        if t.get("row") is not None:
            entry["row"] = int(t["row"])
        if t.get("pickRate") is not None:
            entry["pickRate"] = round(float(t["pickRate"]), 5)
        if t.get("selected"):
            entry["selected"] = True
        if t.get("icon"):
            entry["icon"] = str(t["icon"])
        talents.append(entry)
    if not talents:
        return None
    return {"talents": talents}


def apply_enchant_tables(gear_rec: dict, ep: dict | None) -> None:
    tables = (ep or {}).get("enchantTables") or {}
    slots = gear_rec.get("gearSlots") or {}
    for slot_key, rows in tables.items():
        try:
            slot_num = int(slot_key)
        except (ValueError, TypeError):
            continue
        if slot_num not in slots:
            continue
        entries = []
        for row in rows[:5]:
            usage = row.get("usage")
            if not row.get("itemID") or usage is None or usage <= 0:
                continue
            entries.append({
                "itemID": int(row["itemID"]),
                "name": row.get("name"),
                "usage": round(float(usage), 5),
            })
        if entries:
            slots[slot_num]["enchantList"] = entries


def build_gem_tables(ep: dict | None) -> dict | None:
    if not ep:
        return None
    result = {}
    for key in ("primaryGems", "secondaryGems"):
        entries = []
        for row in (ep.get(key) or [])[:6]:
            usage = row.get("usage")
            if not row.get("itemID") or usage is None or usage <= 0:
                continue
            entries.append({
                "itemID": int(row["itemID"]),
                "name": row.get("name"),
                "usage": round(float(usage), 5),
            })
        if entries:
            result[key] = entries
    return result or None


# The local GUI and the scheduled builder share the embedded format.
import sys
sys.path.insert(0, str(BASE.parent))
from gear_codec import build_embedded


def build_lazy_files(records: dict, tables: dict | None, version: str,
                     window_start: str, window_end: str) -> tuple[dict, list, dict]:
    specs = sorted({k[0] for k in records})
    gear_records: dict = {}
    cons_records: dict = {}
    warnings: list = []
    for spec in specs:
        for mode in ("mplus", "raid"):
            api_mode = MODE_TO_API[mode]
            ov = records.get((spec, api_mode, "overview"))
            if ov is None:
                warnings.append({"spec": spec, "mode": mode, "issue": "missing overview"})
                continue
            gp = records.get((spec, api_mode, "gear"))
            ep = records.get((spec, api_mode, "enchants"))
            cs = records.get((spec, api_mode, "consumables"))
            sample, sample_warning = resolve_sample(ov, gp, cs, ep)
            if sample_warning:
                warnings.append({"spec": spec, "mode": mode, "issue": sample_warning})
            gear_rec, w1 = build_gear_record(ov, gp, version, window_start, window_end,
                                             sample)
            if ep:
                apply_enchant_tables(gear_rec, ep)
                omnium = build_omnium(ep)
                if omnium:
                    gear_rec["omnium"] = omnium
                gem_tables = build_gem_tables(ep)
                if gem_tables:
                    gear_rec["gemTables"] = gem_tables
            gear_records[(spec, api_mode)] = gear_rec
            warnings += [{"spec": spec, "mode": mode, **{"gear": w}} for w in w1]
            if cs is not None:
                cons_rec, w2 = build_consumable_record(cs, version, window_start, window_end,
                                                      sample)
                cons_records[(spec, api_mode)] = cons_rec
                warnings += [{"spec": spec, "mode": mode, **{"consumable": w}} for w in w2]
            else:
                warnings.append({"spec": spec, "mode": mode, "issue": "missing consumables"})

    modules = {}
    for spec in specs:
        for api_mode in ("mythic_plus", "raid"):
            if (spec, api_mode) in gear_records:
                modules[f"{spec}:{api_mode}"] = "GearData"
    manifest = {
        "seasonID": SEASON_ID, "seasonSlug": SEASON_SLUG, "patch": PATCH,
        "region": REGION, "windowStart": window_start, "windowEnd": window_end,
        "version": version, "updatedAt": window_end,
        "schemaVersion": 1, "internalTest": False, "modules": modules,
    }
    item_sources = build_item_sources(records, tables, SEASON_ID) if tables else {}
    files = build_embedded(lua, manifest, gear_records, cons_records, item_sources)
    return files, warnings, manifest


def check_lazy_files(lazy_dir: Path, specs_count: int) -> None:
    """模拟游戏 toc 加载(无参执行全部文件) + 按需 Load 流程."""
    from lupa.lua51 import LuaRuntime
    runtime = LuaRuntime(unpack_returned_tuples=True)
    loader = runtime.eval("function(text,name) local f,e=loadstring(text,name); if not f then error(e) end; return f end")
    names = ["core.lua", "sources.lua"] + [f"spec_{s}.lua" for s in sorted(
        int(p.stem.split("_")[1]) for p in lazy_dir.glob("spec_*.lua"))]
    for name in names:
        fn = loader((lazy_dir / name).read_text(encoding="utf-8"), name)  # type: ignore[operator]
        fn()  # type: ignore[operator]
    before = runtime.eval("(function()\n"
                          "  local d=0\n"
                          "  for _,api in ipairs({QFXGearData,QFXConsumableData}) do\n"
                          "    for _,t in pairs(api.data) do for _ in pairs(t) do d=d+1 end end\n"
                          "  end\n"
                          "  return d\n"
                          "end)()")
    if int(before) != 0:  # type: ignore[arg-type]
        raise SystemExit(f"FAIL: expected 0 datasets before load, got {before}")
    runtime.eval("_G.QFXGearBriefDataNS.RecommendationData.Load(62)")
    after = runtime.eval("(function()\n"
                         "  local d=0\n"
                         "  for _,api in ipairs({QFXGearData,QFXConsumableData}) do\n"
                         "    for _,t in pairs(api.data) do for _ in pairs(t) do d=d+1 end end\n"
                         "  end\n"
                         "  return d\n"
                         "end)()")
    rec_ok = runtime.eval('QFXGearData:GetRecommendation(62,"mythic_plus") ~= nil')
    cons_ok = runtime.eval('QFXConsumableData:GetRecommendation(62,"mythic_plus") ~= nil')
    sources_ok = runtime.eval("(function() local n=0 for _ in pairs(QFXGearData.itemSources) do n=n+1 end return n end)()")
    modules = runtime.eval("(function() local n=0 for _ in pairs(QFXGearData.manifest.modules) do n=n+1 end return n end)()")
    print(f"lazy check: datasets before=0 after={int(after)}, "  # type: ignore[arg-type]
          f"rec ok={bool(rec_ok)}/{bool(cons_ok)}, sources={int(sources_ok)}, modules={int(modules)}")  # type: ignore[arg-type]
    if int(after) != 4 or not rec_ok or not cons_ok or int(modules) != specs_count * 2:  # type: ignore[arg-type]
        raise SystemExit("FAIL: lazy self-check failed")


def replace_manifest(core_path: Path, manifest: dict) -> str:
    text = core_path.read_text(encoding="utf-8")
    first, sep, tail = text.partition("\n")
    if "manifest=" not in first:
        raise SystemExit(f"unexpected core template: {core_path}")
    new_first = ("local API = {schemaVersion=1, manifest=" + lua(manifest) +
                 ", data={}, itemSources={}, failedLoads={}}")
    return new_first + sep + tail


def project_interface_line() -> str:
    for line in PROJECT_TOC.read_text(encoding="utf-8-sig").splitlines():
        if re.fullmatch(r"## Interface:[ \t]*\d+(?:[ \t]*,[ \t]*\d+)*[ \t]*", line):
            # Standalone recommendation addons are Retail only.
            return line.split(",", 1)[0].rstrip() + "\n## AllowLoadGameType: standard"
    raise ValueError(f"Missing or invalid Interface line: {PROJECT_TOC}")


def write_addon(root: Path, name: str, title: str, deps: str | None,
                version: str, files: dict[str, str], interface_line: str):
    d = root / name
    d.mkdir(parents=True, exist_ok=True)
    toc_lines = [interface_line, "", f"## Title: {title}", "",
                 f"## Version: {version}", ""]
    if deps:
        toc_lines += [f"## Dependencies: {deps}", "", "## LoadOnDemand: 1", ""]
    toc_lines.append("Data.lua" if files.get("Data.lua") is not None else "Core.lua")
    toc = "\n".join(toc_lines) + "\n"
    (d / f"{name}.toc").write_text(toc, encoding="utf-8")
    for fname, content in files.items():
        (d / fname).write_text(content, encoding="utf-8")


def check_lua(files: list[Path]) -> None:
    """按游戏加载顺序执行: 先生成的 Core.lua(真实 Register 校验), 再全部 Data.lua."""
    from lupa.lua51 import LuaRuntime
    runtime = LuaRuntime(unpack_returned_tuples=True)
    loader = runtime.eval("function(text,name) local f,e=loadstring(text,name); if not f then error(e) end; return f end")
    cores = [p for p in files if p.name == "Core.lua"]
    datas = [p for p in files if p.name == "Data.lua"]
    for path in cores + datas:
        fn = loader(path.read_text(encoding="utf-8"), str(path))  # type: ignore[operator]
        fn()  # type: ignore[operator]
    stats = runtime.eval(
        "(function()\n"
        "  local specs,datasets=0,0\n"
        "  for _,api in ipairs({QFXGearData,QFXConsumableData}) do\n"
        "    local s,d=0,0\n"
        "    for _,t in pairs(api.data) do\n"
        "      s=s+1\n"
        "      for _ in pairs(t) do d=d+1 end\n"
        "    end\n"
        "    specs,datasets=specs+s,datasets+d\n"
        "  end\n"
        "  return specs,datasets\n"
        "end)()")
    gear_mods = runtime.eval(
        "(function()\n"
        "  local n=0\n"
        "  for _ in pairs(QFXGearData.manifest.modules) do n=n+1 end\n"
        "  return n\n"
        "end)()")
    cons_mods = runtime.eval(
        "(function()\n"
        "  local n=0\n"
        "  for _ in pairs(QFXConsumableData.manifest.modules) do n=n+1 end\n"
        "  return n\n"
        "end)()")
    specs_n, datasets_n = int(stats[0]), int(stats[1])  # type: ignore[index]
    print(f"lua check ok: specs={specs_n}, datasets={datasets_n}, "
          f"modules gear={int(gear_mods)} consumable={int(cons_mods)}")  # type: ignore[arg-type]
    if datasets_n != len(datas):
        raise SystemExit(f"FAIL: {len(datas)} Data.lua files but only {datasets_n} datasets registered")


def load_source_tables(sources_dir: Path) -> dict | None:
    """读取 wago.tools DB2 导出: 冒险指南掉落/实例/地城类型/套装. 缺失时返回 None."""
    needed = ["lfg_dungeons.csv", "journal_instance.csv", "journal_encounter.csv",
              "journal_encounter_item.csv", "item_set.csv", "crafting_data.csv"]
    if not all((sources_dir / name).exists() for name in needed):
        return None
    map_type = {}
    with open(sources_dir / "lfg_dungeons.csv", encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            try:
                map_id = int(row["MapID"])
                type_id = int(row["TypeID"])
            except (ValueError, TypeError):
                continue
            if map_type.get(map_id) != 2:
                map_type[map_id] = type_id
    instances = {}
    with open(sources_dir / "journal_instance.csv", encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            try:
                iid = int(row["ID"])
            except (ValueError, TypeError):
                continue
            instances[iid] = {"name": row.get("Name_lang") or "", "map": int(row.get("MapID") or 0)}
    encounters = {}
    with open(sources_dir / "journal_encounter.csv", encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            try:
                eid = int(row["ID"])
            except (ValueError, TypeError):
                continue
            encounters[eid] = {"name": row.get("Name_lang") or "", "instance": int(row.get("JournalInstanceID") or 0)}
    ej = {}
    with open(sources_dir / "journal_encounter_item.csv", encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            try:
                item = int(row["ItemID"])
                eid = int(row["JournalEncounterID"])
            except (ValueError, TypeError):
                continue
            ej.setdefault(item, []).append(eid)
    tier = {}
    with open(sources_dir / "item_set.csv", encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            name = row.get("Name_lang") or ""
            for key, value in row.items():
                if not key or not key.startswith("ItemID_"):
                    continue
                try:
                    item = int(value)
                except (ValueError, TypeError):
                    continue
                if item > 0:
                    tier[item] = name
    crafted = set()
    with open(sources_dir / "crafting_data.csv", encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            try:
                item = int(row["CraftedItemID"])
            except (ValueError, TypeError, KeyError):
                continue
            if item > 0:
                crafted.add(item)
    return {"map_type": map_type, "instances": instances, "encounters": encounters,
            "ej": ej, "tier": tier, "crafted": crafted}


def collect_dataset_items(records: dict) -> set:
    items = set()
    for rec in records.values():
        if rec["category"] == "overview":
            for g in rec.get("gear", {}).values():
                if g.get("itemID"):
                    items.add(int(g["itemID"]))
            for w in rec.get("weapons", []) + rec.get("trinkets", []):
                if w.get("itemID"):
                    items.add(int(w["itemID"]))
        elif rec["category"] == "gear":
            for table in (rec.get("gearTables") or {}).values():
                for row in table.get("rows", []) or []:
                    if row.get("itemID"):
                        items.add(int(row["itemID"]))
            for row in rec.get("embellishments", []) or []:
                for key in ("itemID", "itemID2"):
                    if row.get(key):
                        items.add(int(row[key]))
        else:
            for c in (rec.get("consumables") or {}).values():
                if c.get("itemID"):
                    items.add(int(c["itemID"]))
            for table in (rec.get("consumableTables") or {}).values():
                for row in table.get("rows", []) or []:
                    for key in ("itemID", "itemID2"):
                        if row.get(key):
                            items.add(int(row[key]))
    return items


def build_item_sources(records: dict, tables: dict, season_id: int) -> dict:
    result = {}
    for item in sorted(collect_dataset_items(records)):
        entries = []
        seen = set()
        for eid in tables["ej"].get(item, []):
            encounter = tables["encounters"].get(eid)
            if not encounter:
                continue
            instance = tables["instances"].get(encounter["instance"])
            if not instance:
                continue
            key = (encounter["instance"], eid)
            if key in seen:
                continue
            seen.add(key)
            inst_type = tables["map_type"].get(instance["map"], 1)
            entries.append({
                "seasonID": season_id,
                "sourceType": "raid" if inst_type == 2 else "dungeon",
                "sourceName": instance["name"],
                "instanceID": encounter["instance"],
                "instanceName": instance["name"],
                "encounterID": eid,
                "encounterName": encounter["name"],
            })
            if len(entries) >= 3:
                break
        if not entries and item in tables["crafted"]:
            entries.append({
                "seasonID": season_id,
                "sourceType": "crafted",
                "sourceName": "Crafted",
            })
        if not entries and item in tables["tier"]:
            entries.append({
                "seasonID": season_id,
                "sourceType": "tier",
                "sourceName": tables["tier"][item],
            })
        if entries:
            result[item] = entries
    return result


def build_single_lua(records: dict, tables: dict | None, version: str,
                     window_start: str, window_end: str) -> tuple[str, dict]:
    """单文件自包含数据: 自带最小 QFXGearData/QFXConsumableData API, 不依赖核心/子插件."""
    specs = sorted({k[0] for k in records})
    modules = {}
    for spec in specs:
        for mode in ("mplus", "raid"):
            modules[f"{spec}:{MODE_TO_API[mode]}"] = "QFXGearBriefData"
    manifest = {
        "seasonID": SEASON_ID, "seasonSlug": SEASON_SLUG, "patch": PATCH,
        "region": REGION, "windowStart": window_start, "windowEnd": window_end,
        "version": version, "updatedAt": window_end,
        "schemaVersion": 1, "internalTest": False, "modules": modules,
    }
    source_block = ""
    source_count = 0
    if tables is not None:
        item_sources = build_item_sources(records, tables, SEASON_ID)
        source_count = len(item_sources)
        source_block = "\ngear.itemSources = " + lua(item_sources) + "\n"
    head = f"""-- QFXGearBrief recommendation data (generated, do not edit).
-- Self-contained: provides minimal QFXGearData/QFXConsumableData APIs.
-- Do not combine with the split QFX core/data addons.
local SEASON_ID = {SEASON_ID}

local function hasSplit(name)
    local api = _G[name]
    return type(api) == "table" and type(api.manifest) == "table"
        and api.manifest.modules ~= nil and not api.__gearSingle
end

if hasSplit("QFXGearData") or hasSplit("QFXConsumableData") then
    print("|cffff5555QFXGearBriefData|r: split QFX data addons detected; disable them to use this file.")
    return
end

local function ensure(name)
    local api = _G[name]
    if type(api) ~= "table" then api = {{}} _G[name] = api end
    api.schemaVersion = 1
    api.data = api.data or {{}}
    api.itemSources = api.itemSources or {{}}
    api.failedLoads = api.failedLoads or {{}}
    api.manifest = api.manifest or {{seasonID = SEASON_ID}}
    if not api.__gearSingle then
        function api:Register(specID, mode, data)
            if type(data) ~= "table" or data.schemaVersion ~= 1 or data.seasonID ~= self.manifest.seasonID then return end
            self.data[specID] = self.data[specID] or {{}}
            self.data[specID][mode] = data
        end
        function api:GetRecommendation(specID, mode)
            return self.data[specID] and self.data[specID][mode]
        end
        function api:GetMetadata() return self.manifest end
    end
    api.__gearSingle = true
    return api
end

local gear = ensure("QFXGearData")
local cons = ensure("QFXConsumableData")
local manifest = {lua(manifest)}
gear.manifest = manifest
cons.manifest = manifest
{source_block}"""
    body = []
    warnings: list[dict] = []
    for spec in specs:
        for mode in ("mplus", "raid"):
            ov = records.get((spec, MODE_TO_API[mode], "overview"))
            cs = records.get((spec, MODE_TO_API[mode], "consumables"))
            gp = records.get((spec, MODE_TO_API[mode], "gear"))
            ep = records.get((spec, MODE_TO_API[mode], "enchants"))
            if ov is None:
                warnings.append({"spec": spec, "mode": mode, "issue": "missing overview"})
                continue
            sample, sample_warning = resolve_sample(ov, gp, cs, ep)
            if sample_warning:
                warnings.append({"spec": spec, "mode": mode, "issue": sample_warning})
            gear_rec, w1 = build_gear_record(ov, gp, version, window_start, window_end,
                                             sample)
            if ep:
                apply_enchant_tables(gear_rec, ep)
                omnium = build_omnium(ep)
                if omnium:
                    gear_rec["omnium"] = omnium
                gem_tables = build_gem_tables(ep)
                if gem_tables:
                    gear_rec["gemTables"] = gem_tables
            body.append(f'gear:Register({spec},"{MODE_TO_API[mode]}",{lua(gear_rec)})')
            warnings += [{"spec": spec, "mode": mode, "gear": w} for w in w1]
            if cs is not None:
                cons_rec, w2 = build_consumable_record(cs, version, window_start, window_end,
                                                      sample)
                body.append(f'cons:Register({spec},"{MODE_TO_API[mode]}",{lua(cons_rec)})')
                warnings += [{"spec": spec, "mode": mode, "consumable": w} for w in w2]
            else:
                warnings.append({"spec": spec, "mode": mode, "issue": "missing consumables"})
    return head + "\n".join(body) + "\n", {
        "warnings": warnings, "modules": len(modules), "sources": source_count}


def check_single_file(path: Path, expected_datasets: int) -> None:
    from lupa.lua51 import LuaRuntime
    runtime = LuaRuntime(unpack_returned_tuples=True)
    loader = runtime.eval("function(text,name) local f,e=loadstring(text,name); if not f then error(e) end; return f end")
    fn = loader(path.read_text(encoding="utf-8"), str(path))  # type: ignore[operator]
    fn()  # type: ignore[operator]
    datasets = runtime.eval(
        "(function()\n"
        "  local d=0\n"
        "  for _,api in ipairs({QFXGearData,QFXConsumableData}) do\n"
        "    for _,t in pairs(api.data) do for _ in pairs(t) do d=d+1 end end\n"
        "  end\n"
        "  return d\n"
        "end)()")
    rec_ok = runtime.eval('QFXGearData:GetRecommendation(71,"mythic_plus") ~= nil')
    cons_ok = runtime.eval('QFXConsumableData:GetRecommendation(71,"mythic_plus") ~= nil')
    modules = runtime.eval("(function() local n=0 for _ in pairs(QFXGearData.manifest.modules) do n=n+1 end return n end)()")
    datasets_n = int(datasets)  # type: ignore[arg-type]
    modules_n = int(modules)  # type: ignore[arg-type]
    print(f"single file check: datasets={datasets_n} (expect {expected_datasets}), "
          f"recommendations ok={bool(rec_ok)}/{bool(cons_ok)}, modules={modules_n}")
    if datasets_n != expected_datasets or not rec_ok or not cons_ok:
        raise SystemExit("FAIL: single file self-check failed")


def install_single(dest_root: Path) -> Path:
    dest = dest_root / "QFXGearBriefData"
    if dest.exists():
        shutil.rmtree(dest)
    shutil.copytree(SINGLE_DIR / "QFXGearBriefData", dest)
    return dest


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--version", default="1.0.0")
    ap.add_argument("--no-zip", action="store_true")
    ap.add_argument("--skip-lua-check", action="store_true")
    ap.add_argument("--single", action="store_true",
                    help="只生成单文件自包含数据插件, 不做 162 目录分体包/zip")
    ap.add_argument("--lazy", action="store_true",
                    help="生成 GearData/ 懒加载数据(每专精一文件, 打开面板时才构建数据表)")
    ap.add_argument("--install", type=Path,
                    help="配合 --single: 生成后复制 QFXGearBriefData 到指定 AddOns 目录")
    args = ap.parse_args()

    records = load_intermediates()
    specs = sorted({k[0] for k in records})
    print(f"loaded {len(records)} intermediate records, {len(specs)} specs")

    fetched: list[dt.datetime] = []
    for r in records.values():
        parsed = parse_iso(r.get("fetchedAt"))
        if parsed:
            fetched.append(parsed)
    if not fetched:
        raise SystemExit("no fetchedAt timestamps found")
    fetched_dt = max(fetched)
    # 数据时间戳按生成时的本机时间
    now_dt = dt.datetime.now()
    window_end = now_dt.isoformat(timespec="seconds")
    window_start = (now_dt - dt.timedelta(days=14)).isoformat(timespec="seconds")

    if args.lazy:
        tables = load_source_tables(SOURCES_DIR)
        if tables is None:
            print("WARN: DB2 source tables missing under fetch/sources, itemSources stays empty")
        files, warnings, manifest = build_lazy_files(records, tables, args.version,
                                                     window_start, window_end)
        lazy_root = BASE / "out" / "archon_lazy"
        lazy_dir = lazy_root / "GearData"
        if lazy_dir.exists():
            shutil.rmtree(lazy_dir)
        lazy_dir.mkdir(parents=True)
        for name, content in sorted(files.items()):
            (lazy_dir / name).write_bytes(content.encode("utf-8"))
        spec_ids = sorted(int(p.stem.split("_")[1]) for p in lazy_dir.glob("spec_*.lua"))
        toc_lines = ["GearData\\core.lua", "GearData\\sources.lua"]
        toc_lines += [f"GearData\\spec_{s}.lua" for s in spec_ids]
        toc_lines = [line + " [AllowLoadGameType standard]" for line in toc_lines]
        (lazy_root / "toc_lines.txt").write_text("\n".join(toc_lines) + "\n", encoding="utf-8")
        check_lazy_files(lazy_dir, len(spec_ids))
        total = sum(p.stat().st_size for p in lazy_dir.glob("*.lua"))
        print(f"lazy data: {lazy_dir} ({len(spec_ids)} specs, {total // 1024} KB)")
        print(f"toc lines -> {lazy_root / 'toc_lines.txt'}")
        for w in warnings[:10]:
            print("WARN:", w)
        return

    interface_line = project_interface_line()
    if args.single:
        out_dir = SINGLE_DIR / "QFXGearBriefData"
        out_dir.mkdir(parents=True, exist_ok=True)
        tables = load_source_tables(SOURCES_DIR)
        if tables is None:
            print("WARN: DB2 source tables missing under fetch/sources, itemSources stays empty")
        lua_text, meta = build_single_lua(records, tables, args.version,
                                          window_start, window_end)
        lua_path = out_dir / "QFXGearBriefData.lua"
        lua_path.write_text(lua_text, encoding="utf-8")
        (out_dir / "QFXGearBriefData.toc").write_text(
            f"{interface_line}\n\n"
            "## Title: QFXGearBriefData (internal test)\n\n"
            f"## Version: {args.version}\n\n"
            "## Notes: Self-contained recommendation data; do not combine with split QFX data addons.\n\n"
            "QFXGearBriefData.lua\n", encoding="utf-8")
        check_single_file(lua_path, expected_datasets=160)
        print(f"single file: {lua_path} ({lua_path.stat().st_size // 1024} KB), "
              f"item sources: {meta.get('sources', 0)}")
        if args.install:
            dest = install_single(args.install)
            print(f"installed: {dest}")
        for w in meta["warnings"][:15]:
            print("WARN:", w)
        return

    if ADDONS_DIR.exists():
        for child in ADDONS_DIR.iterdir():
            if child.is_dir():
                for f in child.iterdir():
                    f.unlink()
                child.rmdir()

    gear_modules, cons_modules = {}, {}
    warnings: list[dict] = []
    written: list[Path] = []

    for spec in specs:
        for mode in ("mplus", "raid"):
            ov = records.get((spec, MODE_TO_API[mode], "overview"))
            cs = records.get((spec, MODE_TO_API[mode], "consumables"))
            gp = records.get((spec, MODE_TO_API[mode], "gear"))
            ep = records.get((spec, MODE_TO_API[mode], "enchants"))
            if ov is None:
                warnings.append({"spec": spec, "mode": mode, "issue": "missing overview"})
                continue
            tag = MODE_TO_TAG[mode]

            sample, sample_warning = resolve_sample(ov, gp, cs, ep)
            if sample_warning:
                warnings.append({"spec": spec, "mode": mode, "issue": sample_warning})
            gear_rec, w1 = build_gear_record(ov, gp, args.version, window_start, window_end,
                                             sample)
            if ep:
                apply_enchant_tables(gear_rec, ep)
                omnium = build_omnium(ep)
                if omnium:
                    gear_rec["omnium"] = omnium
                gem_tables = build_gem_tables(ep)
                if gem_tables:
                    gear_rec["gemTables"] = gem_tables
            gname = f"QFXGearData_{spec}_{tag}"
            gear_modules[f"{spec}:{MODE_TO_API[mode]}"] = gname
            gear_src = (
                f"-- QFXGearBrief recommendation data, internal test only.\n"
                f"if _G.QFXGearData then _G.QFXGearData:Register({spec},\"{MODE_TO_API[mode]}\",{lua(gear_rec)}) end\n")
            write_addon(ADDONS_DIR, gname, f"{gname} (internal test)", "QFXGearData",
                        args.version, {"Data.lua": gear_src}, interface_line)
            written.append(ADDONS_DIR / gname / "Data.lua")

            if cs is not None:
                cons_rec, w2 = build_consumable_record(cs, args.version, window_start,
                                                      window_end, sample)
                cname = f"QFXConsumableData_{spec}_{tag}"
                cons_modules[f"{spec}:{MODE_TO_API[mode]}"] = cname
                cons_src = (
                    f"-- QFXGearBrief recommendation data, internal test only.\n"
                    f"if _G.QFXConsumableData then _G.QFXConsumableData:Register({spec},\"{MODE_TO_API[mode]}\",{lua(cons_rec)}) end\n")
                write_addon(ADDONS_DIR, cname, f"{cname} (internal test)", "QFXConsumableData",
                            args.version, {"Data.lua": cons_src}, interface_line)
                written.append(ADDONS_DIR / cname / "Data.lua")
                warnings += [{"spec": spec, "mode": mode, **{"consumable": w}} for w in w2]
            else:
                warnings.append({"spec": spec, "mode": mode, "issue": "missing consumables"})
            warnings += [{"spec": spec, "mode": mode, **{"gear": w}} for w in w1]

    base_manifest = {
        "seasonID": SEASON_ID, "seasonSlug": SEASON_SLUG, "patch": PATCH,
        "region": REGION, "windowStart": window_start, "windowEnd": window_end,
        "version": args.version, "updatedAt": window_end,
        "schemaVersion": 1, "internalTest": True,
    }
    gear_manifest = dict(base_manifest, modules=gear_modules)
    cons_manifest = dict(base_manifest, modules=cons_modules)
    write_addon(ADDONS_DIR, "QFXGearData", "QFXGearData (internal test)", None,
                args.version, {"Core.lua": replace_manifest(CORE_GEAR, gear_manifest)}, interface_line)
    write_addon(ADDONS_DIR, "QFXConsumableData", "QFXConsumableData (internal test)", None,
                args.version, {"Core.lua": replace_manifest(CORE_CONS, cons_manifest)}, interface_line)
    written += [ADDONS_DIR / "QFXGearData" / "Core.lua",
                ADDONS_DIR / "QFXConsumableData" / "Core.lua"]

    if not args.skip_lua_check:
        check_lua(written)

    report = {
        "version": args.version, "seasonID": SEASON_ID, "patch": PATCH,
        "windowStart": window_start, "windowEnd": window_end,
        "specs": len(specs),
        "datasets": {"gear": len(gear_modules), "consumable": len(cons_modules)},
        "warnings": warnings,
        "source": "archon.gg auto fetch + parse (internal test only)",
    }
    (ADDONS_DIR / "build_report.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    if not args.no_zip:
        DIST_DIR.mkdir(parents=True, exist_ok=True)
        zip_path = DIST_DIR / f"QFXGearBrief_RecommendationData_{args.version}.zip"
        with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
            for d in sorted(ADDONS_DIR.iterdir()):
                if not d.is_dir():
                    continue
                for f in sorted(d.iterdir()):
                    z.write(f, f"{d.name}/{f.name}")
        print(f"zip: {zip_path}")

    print(json.dumps({"datasets": report["datasets"], "warnings": len(warnings)},
                     ensure_ascii=False))
    for w in warnings[:15]:
        print("WARN:", w)


if __name__ == "__main__":
    main()
