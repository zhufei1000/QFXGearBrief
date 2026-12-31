"""CurseForge upload metadata: only the current Retail and Forever versions."""
from pathlib import Path
import sys
import unittest
from unittest.mock import patch
import os
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import upload_curseforge as cf


class CurseForgeVersions(unittest.TestCase):
    def test_toc_interfaces_are_current_only(self):
        self.assertEqual(cf.interface_versions(cf.TOC), [120107, 16001])
        self.assertEqual([cf.interface_name(v) for v in cf.interface_versions(cf.TOC)], ["12.1.7", "1.60.1"])

    @patch("builtins.print")
    def test_one_upload_requires_both_clients(self, _print):
        versions = [{"id": 2, "name": "12.1.7"}, {"id": 4, "name": "1.60.1"}]
        with tempfile.TemporaryDirectory() as folder:
            package = Path(folder) / "QFXGearBrief_1.2.3.zip"
            package.touch()
            args = ["upload", "--tag", "v1.2.3", "--zip", str(package), "--project-id", "123"]
            with patch.object(sys, "argv", args), patch.dict(os.environ, CF_API_TOKEN="test"), \
                    patch.object(cf, "verify") as check, patch.object(cf, "already_uploaded", return_value=False), \
                    patch.object(cf, "api_get", return_value=versions) as lookup, \
                    patch.object(cf, "api_upload", return_value={"id": 10}) as upload:
                self.assertEqual(cf.main(), 0)
                check.assert_called_once_with(package)
                upload.assert_called_once()
                self.assertEqual(upload.call_args.args[-1]["gameVersions"], [2, 4])
                for incomplete in (versions[:1], versions[1:], [versions[0], dict(versions[1], id=2)]):
                    lookup.return_value = incomplete
                    with self.assertRaises(SystemExit):
                        cf.main()
                upload.assert_called_once()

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
