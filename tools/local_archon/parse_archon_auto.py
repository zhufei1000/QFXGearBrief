#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""解析 tools/local_archon/fetch 自动保存的 Archon 页面(in/auto/*.html).

数据来源: <script id="__NEXT_DATA__"> 中 pageProps.page 的结构化数据(不解析 DOM).
只读写本地文件, 不联网.

输入:  tools/local_archon/in/auto/*.html
       tools/local_archon/fetch/urls.json  (文件名 -> specID/mode/category 元数据)
输出:  tools/local_archon/out/auto/<stem>.intermediate.json
       tools/local_archon/out/auto/parse_summary.json

诚实规则: 页面没有的字段写 null; popularity 原样转小数; 不推断不编造.
"""
from __future__ import annotations
import json
import re
from pathlib import Path

BASE = Path(__file__).resolve().parent
IN_DIR = BASE / "in" / "auto"
OUT_DIR = BASE / "out" / "auto"
URLS_FILE = BASE / "fetch" / "urls.json"

NEXT_DATA_RE = re.compile(r'<script[^>]*id="__NEXT_DATA__"[^>]*>(.*?)</script>', re.S | re.I)

GEAR_SLOT_ORDER = [
    "head", "neck", "shoulder", "back", "chest", "wrist",
    "hands", "waist", "legs", "feet", "ring1", "ring2",
]

CONSUMABLE_KEYS = {
    "Flask": "flask",
    "Combat Potion": "potion",
    "Health Potion": "healthPotion",
    "Food Buff": "food",
    "Weapon Buff": "weaponOil",
    "Augment Rune": "augment",
}

STAT_KEY_MAP = {
    "crit": "crit", "haste": "haste", "mastery": "mastery",
    "vers": "versatility", "versatility": "versatility",
    "strength": "strength", "agility": "agility", "intellect": "intellect",
    "stamina": "stamina",
}


def load_page(html_path: Path) -> dict:
    html = html_path.read_text(encoding="utf-8", errors="replace")
    m = NEXT_DATA_RE.search(html)
    if not m:
        raise ValueError("no __NEXT_DATA__")
    data = json.loads(m.group(1))
    page = data.get("props", {}).get("pageProps", {}).get("page")
    if not page:
        raise ValueError("no pageProps.page")
    return page


def parse_pct(text) -> float | None:
    if not text:
        return None
    m = re.search(r"(\d+(?:\.\d+)?)\s*%", str(text))
    if not m:
        return None
    return round(float(m.group(1)) / 100.0, 5)


def parse_count(text) -> int | None:
    if not text:
        return None
    m = re.search(r"([\d,.]+)\s*k?", str(text), re.I)
    if not m:
        return None
    num = m.group(1).replace(",", "")
    try:
        val = float(num)
    except ValueError:
        return None
    if "k" in str(text).lower():
        val *= 1000
    return int(round(val))


def parse_jsx_json(fragment: str):
    """GearIcon 里的 stats/gems/enchants={(...)} 片段: 单引号已在外层, 内部是 JSON."""
    if not fragment:
        return []
    try:
        return json.loads(fragment)
    except Exception:
        return []


def parse_gear_markdown(md: str) -> dict | None:
    """解析 <GearIcon ...>Name</GearIcon> / <ItemIcon ...>Name</ItemIcon> 结构."""
    if not md:
        return None
    out = {
        "itemID": None, "name": None, "icon": None, "bonusIDs": [], "gems": [],
        "enchants": [], "stats": [], "extraInfo": None,
    }
    m = re.search(r"id=\{(\d+)\}", md)
    if m:
        out["itemID"] = int(m.group(1))
    m = re.search(r"icon='([^']+)'", md)
    if m:
        out["icon"] = m.group(1)
    for key in ("stats", "gems", "enchants"):
        m = re.search(key + r"=\{(\[.*?\])\}", md, re.S)
        if m:
            out[key] = parse_jsx_json(m.group(1))
    m = re.search(r"extraInfo='([^']*)'", md)
    if m:
        out["extraInfo"] = m.group(1)
        pcs = re.search(r"pcs=([\d:]+)", m.group(1))
        if pcs:
            out["bonusIDs"] = [int(x) for x in pcs.group(1).split(":") if x]
    m = re.search(r"<span>&nbsp;([^<]+)</span>", md)
    if m:
        out["name"] = m.group(1).strip()
    else:
        m = re.search(r"<GearIcon[^>]*>([^<]+)</GearIcon>", md)
        if m:
            out["name"] = m.group(1).strip()
        else:
            m = re.search(r"<ItemIcon[^>]*>([^<]+)</ItemIcon>", md)
            if m:
                out["name"] = m.group(1).strip()
    if "<BadgeLabel>BiS</BadgeLabel>" in md:
        out["bis"] = True
    if out["name"]:
        cleaned = out["name"].replace("&nbsp;", " ").strip()
        cleaned = re.sub(r"^(?:BiS|Very Rare)\s+", "", cleaned).strip()
        out["name"] = cleaned or None
    return out


def parse_gear_item(entry: dict, slot: str | None = None) -> dict:
    parsed = parse_gear_markdown(entry.get("icon", "")) or {}
    parsed["slot"] = slot
    parsed["popularity"] = parse_pct(entry.get("topLabel"))
    parsed["parses"] = parse_count(entry.get("bottomLabel"))
    parsed["isPlaceholder"] = bool(entry.get("isPlaceholder"))
    return parsed


def parse_selected_nodes(nodes) -> list[dict]:
    out = []
    for n in nodes or []:
        if isinstance(n, list) and n:
            out.append({"nodeId": n[0], "rank": n[1] if len(n) > 1 else 1})
    return out


def find_section(page: dict, component: str) -> dict | None:
    for s in page.get("sections", []):
        if s.get("component") == component:
            return s.get("props") or {}
    return None


def hero_tree_name(page: dict, change_set: dict, hero_spec_id) -> str | None:
    try:
        key = f"{change_set['className']}_{change_set['specName']}_{change_set['changeSetId']}"
        bp = page.get("talentTreeBlueprints", {}).get(key) or {}
        for t in bp.get("heroTrees", []) or []:
            if t.get("id") == hero_spec_id:
                return t.get("name")
    except Exception:
        pass
    return None


def extract_season(page: dict) -> int | None:
    text = ""
    desc = page.get("description")
    if isinstance(desc, str):
        text += desc
    for s in page.get("sections", []):
        t = (s.get("props") or {}).get("description")
        if isinstance(t, str):
            text += " " + t
    m = re.search(r"Season\s+(\d+)", text)
    return int(m.group(1)) if m else None


GEAR_TABLE_SLOTS = {
    "Main-Hand": (16,), "Off-Hand": (17,), "Trinket": (13, 14), "Rings": (11, 12),
    "Head": (1,), "Neck": (2,), "Shoulders": (3,), "Back": (15,), "Chest": (5,),
    "Wrist": (9,), "Gloves": (10,), "Belt": (6,), "Legs": (7,), "Feet": (8,),
}


def parse_embellishments(md_table: dict) -> list[dict]:
    """装饰组合榜: ItemIcon 主/副两件 + '主 / 副' 名称."""
    rows = []
    for row in md_table.get("data", []) or []:
        md = row.get("item", "")
        ids = []
        for value in re.findall(r"<ItemIcon[^>]*id=\{(\d+)\}", md):
            item_id = int(value)
            if item_id > 0 and item_id not in ids:
                ids.append(item_id)
        names = []
        for name in re.findall(r"<ItemIcon[^>]*>([^<]+)</ItemIcon>", md):
            cleaned = name.replace("&nbsp;", " ").strip()
            if cleaned and cleaned.lower() != "none":
                names.append(cleaned)
        if not ids or not names:
            continue
        entry = {"itemID": ids[0], "name": names[0]}
        if len(ids) > 1 and len(names) > 1 and names[1] != names[0]:
            entry["itemID2"] = ids[1]
            entry["name2"] = names[1]
        elif len(ids) == 1 and len(names) > 1 and names[1] == names[0]:
            entry["duplicate"] = True
        entry["popularity"] = parse_pct(row.get("popularity"))
        rows.append(entry)
    return rows


def parse_throughput(value) -> int | None:
    text = re.sub(r"<[^>]*>", "", str(value or "")).strip()
    if re.fullmatch(r"(?:\d+|\d{1,3}(?:,\d{3})+)", text):
        return int(text.replace(",", "")) or None
    return None


def parse_gear_page(page: dict) -> dict:
    result: dict = {"gearTables": {}}
    section = find_section(page, "BuildsGearTablesSection")
    if not section:
        return result
    for table in section.get("tables", []) or []:
        header = ((table.get("columns") or {}).get("item") or {}).get("header", "")
        m = re.search(r">([^<]+)</ImageIcon>", header)
        label = m.group(1).strip() if m else ""
        slot_ids = GEAR_TABLE_SLOTS.get(label)
        if not slot_ids:
            continue
        rows = []
        for row in table.get("data", []) or []:
            item = parse_gear_markdown(row.get("item", "")) or {}
            item["popularity"] = parse_pct(row.get("popularity"))
            if label in ("Main-Hand", "Off-Hand", "Trinket"):
                item["dps"] = parse_throughput(row.get("dps"))
                item["hps"] = parse_throughput(row.get("hps"))
            max_key = re.sub(r"<[^>]+>", "", row.get("maxKey", "") or "").strip()
            item["maxKey"] = max_key or None
            if item.get("itemID"):
                rows.append(item)
        for slot in slot_ids:
            result["gearTables"][str(slot)] = {"label": label, "rows": rows}
    emb = find_section(page, "BuildsEmbellishmentsSection")
    if emb:
        result["embellishments"] = parse_embellishments(emb.get("table") or {})
    return result


def parse_enchants_page(page: dict) -> dict:
    result: dict = {"omniumTalents": [], "omniumRowLabels": [],
                    "enchantTables": {}, "primaryGems": [], "secondaryGems": []}
    section = find_section(page, "BuildsOmniumFolioSection")
    if section:
        for talent in section.get("talents", []) or []:
            defn = talent.get("definition") or {}
            result["omniumTalents"].append({
                "spellId": defn.get("spellId"),
                "name": defn.get("name"),
                "icon": defn.get("icon"),
                "row": defn.get("rowIndex"),
                "column": defn.get("columnIndex"),
                "pickRate": talent.get("pickRate"),
                "selected": bool(talent.get("isSelected")),
            })
        result["omniumRowLabels"] = section.get("rowLabels") or []

    tables_section = find_section(page, "BuildsEnchantTablesSection")
    if tables_section:
        for table in tables_section.get("tables", []) or []:
            header = ((table.get("columns") or {}).get("item") or {}).get("header", "")
            m2 = re.search(r">([^<]+)</ImageIcon>", header)
            label = m2.group(1).strip() if m2 else ""
            slot_ids = GEAR_TABLE_SLOTS.get(label)
            if not slot_ids:
                continue
            rows = []
            for row in table.get("data", []) or []:
                item = parse_gear_markdown(row.get("item", "")) or {}
                item["usage"] = parse_pct(row.get("popularity"))
                if item.get("itemID"):
                    rows.append(item)
            for slot in slot_ids:
                result["enchantTables"][str(slot)] = rows[:5]

    for component, key in (("BuildsPrimaryGemsSection", "primaryGems"),
                           ("BuildsSecondaryGemsSection", "secondaryGems")):
        gems_section = find_section(page, component)
        rows = []
        if gems_section:
            for row in (gems_section.get("table") or {}).get("data", []) or []:
                item = parse_gear_markdown(row.get("item", "")) or {}
                item["usage"] = parse_pct(row.get("popularity"))
                if item.get("itemID"):
                    rows.append(item)
        result[key] = rows[:6]
    return result


def parse_overview(page: dict) -> dict:
    result = {"stats": [], "statMedians": {}, "talentSets": [],
              "gear": {}, "weapons": [], "trinkets": [], "specHeroPopularity": None}

    stat = find_section(page, "BuildsStatPrioritySection")
    if stat:
        for s in stat.get("stats", []):
            item = {
                "name": s.get("name"), "order": s.get("order"),
                "value": s.get("value"), "interval": s.get("interval"),
            }
            result["stats"].append(item)
            key = STAT_KEY_MAP.get(str(s.get("name", "")).lower())
            val = s.get("value")
            if key and val:
                result["statMedians"][key] = val
        secondary = {"crit", "haste", "mastery", "versatility"}
        ordered = []
        for s in sorted(stat.get("stats", []), key=lambda x: x.get("order") or 99):
            key = STAT_KEY_MAP.get(str(s.get("name", "")).lower())
            if key in secondary and key not in ordered:
                ordered.append(key)
        result["statOrder"] = ordered

    talent = find_section(page, "BuildsTalentTreeBuildSection")
    if talent:
        for ts in talent.get("talentTreeBuildSets", []):
            for tile in ts.get("metricTiles", []) or []:
                if tile.get("label") == "Spec & Hero Popularity":
                    result["specHeroPopularity"] = parse_pct(tile.get("value"))
            for idx, alt in enumerate(ts.get("alternatives", []) or []):
                tree = alt.get("talentTree") or {}
                dehydrated = tree.get("dehydratedBuild") or {}
                change_set = dehydrated.get("changeSet") or {}
                hero_id = dehydrated.get("heroSpecId")
                result["talentSets"].append({
                    "title": alt.get("title"),
                    "index": idx,
                    "popularity": parse_pct(alt.get("popularity")),
                    "keystoneLevel": alt.get("keystoneLevel"),
                    "isDefault": bool(alt.get("isDefaultSelection")),
                    "heroSpecId": hero_id,
                    "heroTreeName": hero_tree_name(page, change_set, hero_id),
                    "changeSetId": change_set.get("changeSetId"),
                    "isLatestRevision": tree.get("isLatestRevision"),
                    "exportCode": (tree.get("exportCodeParams") or {}).get("exportCode"),
                    "selectedNodes": parse_selected_nodes(dehydrated.get("selectedNodes")),
                    "reportUrl": alt.get("reportUrl"),
                })

    gear_sec = find_section(page, "BuildsBestInSlotGearSection")
    if gear_sec:
        for i, entry in enumerate(gear_sec.get("gear", [])):
            slot = GEAR_SLOT_ORDER[i] if i < len(GEAR_SLOT_ORDER) else f"unknown{i}"
            result["gear"][slot] = parse_gear_item(entry, slot)
        result["weapons"] = [parse_gear_item(e) for e in gear_sec.get("weapons", [])]
        result["trinkets"] = [parse_gear_item(e, "trinket") for e in gear_sec.get("trinkets", [])]
    return result


def parse_consumables(page: dict) -> dict:
    result = {"consumables": {}, "consumableTables": {}}

    best = find_section(page, "BuildsBestConsumablesSection")
    if best:
        for b in best.get("itemBreakdowns", []) or []:
            key = CONSUMABLE_KEYS.get(b.get("slotLabel"))
            if not key:
                continue
            item = parse_gear_markdown(b.get("itemMarkdown", "")) or {}
            item["usage"] = parse_pct(b.get("popularityMarkdown"))
            item["slotLabel"] = b.get("slotLabel")
            result["consumables"][key] = item

    tables = find_section(page, "BuildsConsumableTablesSection")
    if tables:
        for t in tables.get("tables", []) or []:
            rows = []
            for row in t.get("data", []) or []:
                md = row.get("item", "")
                ids = [int(x) for x in re.findall(r"<ItemIcon[^>]*id=\{(\d+)\}", md) if int(x) > 0]
                if not ids:
                    continue
                item = parse_gear_markdown(md) or {}
                item["itemID"] = ids[0]
                item["usage"] = parse_pct(row.get("popularity"))
                item["maxKey"] = row.get("maxKey")
                item["dps"] = row.get("dps")
                if len(ids) > 1 and ids[1] != ids[0]:
                    item["itemID2"] = ids[1]
                if item.get("itemID"):
                    rows.append(item)
            header = ((t.get("columns") or {}).get("item") or {}).get("header", "")
            label = None
            m = re.search(r"</ImageIcon>([^<]*)</ImageIcon>", header) or re.search(r">([^<]+)</ImageIcon>", header)
            if m:
                label = m.group(1).strip()
            if not label:
                m = re.search(r"src='[^']*'>([^<]*)", header)
                if m:
                    label = m.group(1).strip()
            label = (label or "unknown").replace("</ImageIcon>", "").strip() or "unknown"
            key = CONSUMABLE_KEYS.get(label) or label.lower().replace(" ", "_")
            result["consumableTables"][key] = {"label": label, "rows": rows}
    return result


def build_intermediate(html_path: Path, meta: dict, fetched_at: str | None = None) -> dict:
    page = load_page(html_path)
    record = {
        "schemaVersion": 2,
        "source": "archon-auto",
        "specID": meta["specID"],
        "className": meta["className"],
        "specName": meta["specName"],
        "mode": meta["mode"],
        "category": meta["category"],
        "url": meta["url"],
        "fetchedAt": fetched_at,
        "lastUpdated": page.get("lastUpdated"),
        "totalParses": page.get("totalParses"),
        "season": extract_season(page),
        "difficultyLabel": None,
        "encounterLabel": page.get("selectedEncounter"),
        "title": re.sub(r"<[^>]+>", "", str(page.get("title") or "")).strip() or None,
    }
    for opt in page.get("difficultyOptions", []) or []:
        if opt.get("value") == page.get("selectedDifficulty"):
            record["difficultyLabel"] = opt.get("label")
            break
    if meta["category"] == "overview":
        record.update(parse_overview(page))
    elif meta["category"] == "gear":
        record.update(parse_gear_page(page))
    elif meta["category"] == "enchants":
        record.update(parse_enchants_page(page))
    else:
        record.update(parse_consumables(page))
    return record


def main() -> None:
    meta_by_file = {}
    for u in json.loads(URLS_FILE.read_text(encoding="utf-8")):
        meta_by_file[u["file"]] = u

    manifest_pages = {}
    manifest_file = IN_DIR / "fetch_manifest.json"
    if manifest_file.exists():
        manifest_pages = json.loads(manifest_file.read_text(encoding="utf-8")).get("pages", {})

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    summary = {"parsed": 0, "failed": [], "issues": []}
    for html_path in sorted(IN_DIR.glob("*.html")):
        meta = meta_by_file.get(html_path.name)
        if not meta:
            summary["failed"].append(f"{html_path.name}: no meta in urls.json")
            continue
        fetched_at = (manifest_pages.get(html_path.name) or {}).get("fetchedAt")
        try:
            record = build_intermediate(html_path, meta, fetched_at)
        except Exception as e:
            summary["failed"].append(f"{html_path.name}: {e}")
            continue
        out_path = OUT_DIR / (html_path.stem + ".intermediate.json")
        out_path.write_text(json.dumps(record, ensure_ascii=False, indent=2), encoding="utf-8")
        summary["parsed"] += 1

        issues = []
        if record["category"] == "overview":
            if not record.get("talentSets"):
                issues.append("no talentSets")
            if len(record.get("gear", {})) != 12:
                issues.append(f"gear slots={len(record.get('gear', {}))}")
            if not record.get("specHeroPopularity"):
                issues.append("no specHeroPopularity")
            for ts in record.get("talentSets", []):
                if not ts.get("exportCode"):
                    issues.append(f"talentSet '{ts.get('title')}' missing exportCode")
        elif record["category"] == "gear":
            tables = record.get("gearTables") or {}
            if len(tables) < 10:
                issues.append(f"gearTables={len(tables)}")
        elif record["category"] == "enchants":
            if len(record.get("omniumTalents") or []) < 8:
                issues.append(f"omniumTalents={len(record.get('omniumTalents') or [])}")
        else:
            if len(record.get("consumables", {})) < 4:
                issues.append(f"consumables={len(record.get('consumables', {}))}")
        if issues:
            summary["issues"].append({"file": html_path.name, "issues": issues})

    (OUT_DIR / "parse_summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({
        "parsed": summary["parsed"],
        "failed": len(summary["failed"]),
        "filesWithIssues": len(summary["issues"]),
    }, ensure_ascii=False))
    if summary["failed"]:
        for f in summary["failed"][:10]:
            print("FAIL:", f)
    if summary["issues"]:
        for it in summary["issues"][:10]:
            print("ISSUE:", it["file"], it["issues"])


if __name__ == "__main__":
    main()
