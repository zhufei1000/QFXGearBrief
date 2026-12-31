"""Retail weapon and trinket rankings by role, mode and equipment slot."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools/local_archon"))
from build_archon_data import build_gear_record
from parse_archon_auto import parse_gear_page


class TrinketRanking(unittest.TestCase):
    def setUp(self):
        rows = [
            (101, "90%", "999", "1,001"),
            (102, "5%", "1,000", "999"),
            (103, "0.1%", "1,000", "1,002"),
            (104, "0.1%", None, "0"),
            (105, "0.1%", "—", None),
        ]
        tables = [{
            "columns": {"item": {"header": f"<ImageIcon>{slot}</ImageIcon>"}},
            "data": [{"item": f"<ItemIcon id={{{item}}}>Test</ItemIcon>",
                      "popularity": usage, "dps": f"<Styled>{dps}</Styled>", "hps": hps}
                     for item, usage, dps, hps in rows],
        } for slot in ("Trinket", "Rings", "Neck", "Main-Hand", "Off-Hand")]
        self.page = parse_gear_page({"sections": [
            {"component": "BuildsGearTablesSection", "props": {"tables": tables}}]})

    def build(self, spec, expected, metric=None, values=None):
        for mode in ("raid", "mplus"):
            overview = {"specID": spec, "totalParses": 50, "mode": mode, "gear": {}}
            record, _ = build_gear_record(overview, self.page, "1", "start", "end")
            slots = record["gearSlots"]
            self.assertEqual(slots[13]["rankedItems"], expected)
            self.assertEqual([i["itemID"] for i in slots[13]["top3"]], expected[:3])
            self.assertEqual(slots[14]["top3"], slots[13]["top3"][1:])
            self.assertEqual(slots[13].get("trinketMetric"), metric)
            key = metric.lower() if metric else "popularity"
            by_id = {r["itemID"]: r.get(key) or 0 for r in self.page["gearTables"]["13"]["rows"]}
            self.assertEqual(slots[13]["rankValues"], [by_id[i] for i in expected])
            self.assertEqual([i.get("throughput") for i in slots[13]["top3"]],
                             values or [None] * 3)
            for slot in (2, 11):
                self.assertEqual(slots[slot]["rankedItems"], [101, 102, 103, 104, 105])
                self.assertNotIn("trinketMetric", slots[slot])
                self.assertNotIn("throughput", slots[slot]["top3"][0])
            self.assertEqual(next(i["usage"] for i in slots[13]["top3"]
                                  if i["itemID"] == 103), .001)

    def test_role_and_stable_ties(self):
        self.build(63, [102, 103, 101, 104, 105], "DPS", [1000, 1000, 999])
        for spec in (65, 105, 256, 257, 264, 270, 1468):
            self.build(spec, [103, 101, 102, 104, 105], "HPS", [1002, 1001, 999])
        for spec in (66, 73, 104, 250, 268, 581):
            self.build(spec, [101, 102, 103, 104, 105])

    def test_missing_healing_does_not_use_damage(self):
        for row in self.page["gearTables"]["13"]["rows"]:
            row.pop("hps")
        self.build(270, [101, 102, 103, 104, 105], "HPS")

    def test_weapons_including_tanks(self):
        off = self.page["gearTables"]["17"]["rows"]
        off[0].update(dps=1001, hps=1003)
        for spec in (63, 66, 73, 104, 250, 268, 581, 270):
            for mode in ("raid", "mplus"):
                overview = {"specID": spec, "totalParses": 50, "mode": mode, "gear": {}}
                record, _ = build_gear_record(overview, self.page, "1", "start", "end")
                slots = record["gearSlots"]
                for slot in (16, 17):
                    self.assertEqual(slots[slot]["weaponMetric"], "HPS" if spec == 270 else "DPS")
                    self.assertNotIn("trinketMetric", slots[slot])
                    self.assertEqual(slots[slot]["rankedItems"][-2:], [104, 105])
                    self.assertEqual(slots[slot]["rankValues"][-2:], [0, 0])
                    self.assertEqual(slots[slot]["rankValues"][0], slots[slot]["top3"][0]["throughput"])
                self.assertEqual(slots[16]["rankedItems"][:3],
                                 [103, 101, 102] if spec == 270 else [102, 103, 101])
                self.assertEqual(slots[17]["top3"][0]["itemID"], 101)
                self.assertEqual(slots[17]["top3"][0]["throughput"], 1003 if spec == 270 else 1001)


if __name__ == "__main__":
    unittest.main()
