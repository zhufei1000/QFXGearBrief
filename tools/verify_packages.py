"""Verify one shared addon ZIP and the files actually loaded by each client."""
import argparse
from pathlib import Path
import zipfile

if __package__:
    from .package_recommendations import ADDON, ROOT, TOC, dependency_closure, toc_entries, toc_version
else:
    from package_recommendations import ADDON, ROOT, TOC, dependency_closure, toc_entries, toc_version


def client_files(game_type):
    entries = list(toc_entries(TOC, game_type))
    assert len(entries) == len(set(entries)), f"Duplicate {game_type} entry"
    files = set(dependency_closure(TOC, game_type))
    branch, excluded = ("GearData", "Forever") if game_type == "standard" else ("Forever", "GearData")
    required = {p.relative_to(ROOT).as_posix() for p in (ROOT / branch).rglob("*.lua")}
    assert required and required <= files, f"Missing {branch} modules: {sorted(required - files)}"
    assert not any(name.startswith(excluded + "/") for name in files), f"{excluded} leaked into {game_type}"
    return files


def verify(path):
    if not __debug__:
        raise RuntimeError("Package verification requires Python assertions enabled")
    assert path.name == f"{ADDON}_{toc_version(TOC)}.zip", "Package name/version mismatch"
    metadata = TOC.read_text(encoding="utf-8-sig").splitlines()
    assert "## AllowLoadGameType: standard, camelot" in metadata
    assert "## Interface: 120107, 16001" in metadata
    retail, forever = client_files("standard"), client_files("camelot")
    expected = retail | forever | {"LICENSE", TOC.name}
    expected = {f"{ADDON}/{rel}" for rel in expected}
    with zipfile.ZipFile(path) as archive:
        names = set(archive.namelist())
        assert len(names) == len(archive.namelist()), "Duplicate archive members"
        assert names == expected, f"Unexpected or missing files: {sorted(names ^ expected)}"
        forbidden = (".md", ".json", ".py", ".pyc", ".bak", ".log", ".txt", ".zip", ".tmp", ".har")
        assert not any(name.lower().endswith(forbidden) for name in names), "Clean payload violation"
        assert [n for n in names if n.lower().endswith(".toc")] == [f"{ADDON}/{TOC.name}"]
        assert archive.testzip() is None, "ZIP integrity check failed"
        for name in names:
            assert archive.read(name) == (ROOT / name.split("/", 1)[1]).read_bytes(), f"Source mismatch: {name}"
    print(f"PASS {path.name}: {len(names)} files, one TOC, verified Retail and Forever dependencies")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    verify(parser.parse_args().package)
