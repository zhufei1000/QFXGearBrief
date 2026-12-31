"""Verify TOC/XML dependency closure and cleanliness of loadable addon ZIPs."""
import argparse
from pathlib import Path
import posixpath
import zipfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
ADDON = (ROOT / "QFXGearBrief.toc").stem


def verify(path):
    with zipfile.ZipFile(path) as archive:
        names=set(archive.namelist())
        assert len(names)==len(archive.namelist()),"Duplicate archive members"
        forbidden=(".md",".json",".py",".pyc",".bak",".log",".txt",".zip",".tmp",".har")
        assert not any(x.lower().endswith(forbidden) for x in names), "Clean payload violation"
        tocs=[x for x in names if x.endswith(".toc")]
        assert {toc.split("/")[0] for toc in tocs}=={ADDON}, f"Expected only the {ADDON} addon root"
        assert tocs == [f"{ADDON}/{ADDON}.toc"], "Unexpected addon manifest"
        assert archive.testzip() is None, "ZIP integrity check failed"
        toc_data = archive.read(tocs[0]).decode("utf-8-sig").splitlines()
        forever = any(line.startswith("## AllowLoadGameType:") and "camelot" in line for line in toc_data)
        manifest = ROOT / ("Forever" if forever else "") / f"{ADDON}.toc"
        assert toc_data == manifest.read_text(encoding="utf-8-sig").splitlines(), "TOC differs from source"
        if path.name.startswith(ADDON+"_"):
            assert path.name.startswith(ADDON+"_Forever_") == forever, "ZIP edition mismatch"
        assert f"{ADDON}/LICENSE" in names
        data = ROOT / ("Forever/Data" if forever else "GearData")
        modules = {f"{ADDON}/{item.relative_to(ROOT).as_posix()}" for item in data.glob("*.lua")}
        if forever:
            modules.add(f"{ADDON}/Forever/BuildLoader.lua")
        assert modules and modules <= names, f"Missing data modules: {sorted(modules-names)}"
        checked=set()
        def visit(name):
            assert name in names,"Missing dependency: "+name
            if name in checked:return
            checked.add(name)
            if name.endswith(".xml"):
                tree=ET.fromstring(archive.read(name))
                for node in tree.iter():
                    file=node.attrib.get("file")
                    if file:visit(posixpath.normpath(posixpath.join(posixpath.dirname(name),file.replace("\\","/"))))
        for toc in tocs:
            root=toc.split("/")[0]
            assert toc==root+"/"+root+".toc"
            for raw in archive.read(toc).decode("utf-8-sig").splitlines():
                line=raw.strip()
                if not line or line.startswith("#"):continue
                line=line.split("[",1)[0].strip()
                if line:visit(posixpath.normpath(posixpath.join(root,line.replace("\\","/"))))
        unreferenced = sorted(name for name in names - checked if name.lower().endswith((".lua", ".xml")))
        assert not unreferenced, f"Scripts outside TOC/XML load order: {unreferenced}"
        print(f"PASS {path.name}: {len(tocs)} addon roots, {len(names)} files; TOC/XML closure and clean payload")


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("packages",nargs="+",type=Path)
    for path in p.parse_args().packages:verify(path)
