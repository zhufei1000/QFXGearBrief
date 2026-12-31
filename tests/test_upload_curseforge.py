"""CurseForge upload metadata: only the current Retail and Forever versions."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import upload_curseforge as cf


class CurseForgeVersions(unittest.TestCase):
    def test_toc_interfaces_are_current_only(self):
        self.assertEqual(cf.interface_versions(cf.TOC), [120107])
        self.assertEqual(cf.interface_versions(cf.FOREVER_TOC), [16001])
        self.assertEqual([cf.interface_name(v) for v in cf.interface_versions(cf.TOC)], ["12.1.7"])
        self.assertEqual([cf.interface_name(v) for v in cf.interface_versions(cf.FOREVER_TOC)], ["1.60.1"])

    def test_edition_metadata(self):
        self.assertEqual(cf.edition_toc("retail"), cf.TOC)
        self.assertEqual(cf.edition_toc("forever"), cf.FOREVER_TOC)
        self.assertEqual(cf.edition_zip_name("v2.3.76", "retail"), "QFXGearBrief_2.3.76.zip")
        self.assertEqual(cf.edition_zip_name("v2.3.76", "forever"), "QFXGearBrief_Forever_2.3.76.zip")

    def test_resolve_only_requested_versions(self):
        available = [
            {"id": 1, "name": "12.1.5", "gameVersionTypeID": 1},
            {"id": 2, "name": "12.1.7", "gameVersionTypeID": 1},
            {"id": 3, "name": "12.1.7", "gameVersionTypeID": 99},
            {"id": 4, "name": "1.60.1", "gameVersionTypeID": 18},
            {"id": 5, "name": "1.60.0", "gameVersionTypeID": 18},
        ]
        self.assertEqual(cf.resolve_game_versions(available, ["12.1.7"]), ([2], []))
        self.assertEqual(cf.resolve_game_versions(available, ["1.60.1"]), ([4], []))
        self.assertEqual(cf.resolve_game_versions(available, ["12.1.7", "1.60.1"]), ([2, 4], []))
        self.assertEqual(cf.resolve_game_versions(available, ["1.59.0"]), ([], ["1.59.0"]))


if __name__ == "__main__":
    unittest.main()
