"""Build the installable Retail and Forever addon ZIPs from their TOC/XML dependency closure."""
from pathlib import Path
import argparse
import posixpath
import re
import zipfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
TOC = ROOT / "QFXGearBrief.toc"
FOREVER_TOC = ROOT / "Forever" / "QFXGearBrief.toc"
ADDON = TOC.stem
VERSION = r"(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)"


def toc_version(path):
    match = re.search(rf"^## Version:\s*v?({VERSION})\s*$",
                      path.read_text(encoding="utf-8-sig"), re.MULTILINE)
    if not match:
        raise ValueError(f"{path.relative_to(ROOT)} must declare a three-part version such as v2.3.0")
    return match.group(1)


def toc_entries(path):
    for raw in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        line = line.split("[", 1)[0].strip()
        if line:
            yield line.replace("\\", "/")


def dependency_closure(toc_path):
    """Resolve TOC/XML references and local texture assets into root-relative paths."""
    seen = set()
    files = []

    def visit(rel):
        rel = posixpath.normpath(rel)
        if rel in seen:
            return
        if rel == ".." or rel.startswith("../") or rel.startswith("/"):
            raise ValueError(f"Unsafe dependency path: {rel}")
        src = ROOT / rel
        if not src.is_file():
            raise FileNotFoundError(f"Missing dependency {rel} referenced by {toc_path.relative_to(ROOT)}")
        seen.add(rel)
        files.append(rel)
        if rel.lower().endswith(".xml"):
            base = posixpath.dirname(rel)
            for node in ET.fromstring(src.read_bytes()).iter():
                ref = node.attrib.get("file")
                if ref:
                    visit(posixpath.join(base, ref.replace("\\", "/")))

    for entry in toc_entries(toc_path):
        visit(entry)

    # Texture files are referenced from loaded Lua code rather than TOC/XML.
    lua_text = "\n".join(
        (ROOT / rel).read_text(encoding="utf-8", errors="ignore")
        for rel in files if rel.lower().endswith(".lua")
    )
    texture_root = ROOT / "texture"
    if texture_root.is_dir():
        for asset in sorted(texture_root.rglob("*")):
            if asset.is_file() and re.search(
                    rf"(?<![A-Za-z0-9_.-]){re.escape(asset.name)}(?![A-Za-z0-9_.-])", lua_text):
                rel = asset.relative_to(ROOT).as_posix()
                if rel not in seen:
                    seen.add(rel)
                    files.append(rel)
    return files


def write_zip(path, files, toc_source):
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.write(toc_source, f"{ADDON}/{ADDON}.toc")
        for rel in sorted(files):
            if rel.lower().endswith(".toc") or rel == "LICENSE":
                continue
            archive.write(ROOT / rel, f"{ADDON}/{rel}")
        archive.write(ROOT / "LICENSE", f"{ADDON}/LICENSE")


def build_all(tag=None):
    version = toc_version(TOC)
    forever_version = toc_version(FOREVER_TOC)
    if forever_version != version:
        raise ValueError(
            f"Forever TOC version v{forever_version} does not match Retail TOC version v{version}"
        )
    if tag is not None and tag != f"v{version}":
        raise ValueError(f"Release tag {tag!r} does not match TOC version v{version}")
    out = ROOT / "dist"
    out.mkdir(exist_ok=True)
    retail = out / f"{ADDON}_{version}.zip"
    forever = out / f"{ADDON}_Forever_{version}.zip"
    write_zip(retail, dependency_closure(TOC), TOC)
    write_zip(forever, dependency_closure(FOREVER_TOC), FOREVER_TOC)
    return retail, forever


def build(tag=None):
    """Build both packages and return the Retail ZIP path for existing callers."""
    return build_all(tag)[0]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", help="Require the release tag to match the TOC version")
    args = parser.parse_args()
    for package in build_all(args.tag):
        print(package)
