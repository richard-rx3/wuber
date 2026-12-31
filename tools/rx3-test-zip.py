"""Make a local WoW Forever test ZIP from the checked-out RX3 branch. No host uploads."""
from pathlib import Path
import hashlib
import re
import zipfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "Wuber"


def check(condition, message):
    if not condition:
        raise SystemExit(message)


def main():
    toc = (ADDON / "Wuber.toc").read_text(encoding="utf-8-sig")
    version = re.search(r"^## Version: (4\.2\.[1-6])$", toc, re.M)
    check(version and "## X-Wuber-Test-Build: 1" in toc, "Expected an RX3 test manifest")
    check("X-Curse-Project-ID" not in toc, "Test packages must not specify a public project")
    v = version[1]
    check('W.VERSION = "' + v + '"' in (ADDON / "Core/Base.lua").read_text(encoding="utf-8"),
          "Version mismatch in Core/Base.lua")
    modules = [s.strip().replace(chr(92), "/") for s in toc.splitlines()
               if s.strip() and not s.lstrip().startswith("#")]
    check(len(modules) == len(set(modules)) and all(m.endswith(".lua") for m in modules),
          "Unexpected or repeated module")
    assets = sorted(p.relative_to(ADDON).as_posix() for p in (ADDON / "Media").rglob("*") if p.is_file())
    # Pin the inherited binary set and reject incomplete checkouts and stray files.
    h = hashlib.sha256()
    for rel in assets:
        p = ADDON / rel
        check(not p.is_symlink() and p.resolve().is_relative_to(ADDON), "Unexpected media path")
        data = p.read_bytes()
        if rel.endswith(".txt"):
            data = data.replace(b"\r\n", b"\n")
        h.update(rel.encode("utf8") + b"\0" + hashlib.sha256(data).digest())
    check(h.hexdigest() == "f9fcd381cbc15ce7dae10a9b50ed3f623e1acbfd366f06f96b76b8ed4cef6bb8", "Incomplete or modified 4.2.0 media folder")
    ET.parse(ADDON / "Bindings.xml")
    files = ["Wuber.toc", "Bindings.xml", "LICENSE"] + modules + assets
    dest = ROOT / ("Wuber-RX3-" + v + "-test.zip")
    temp = dest.with_suffix(".zip.part")
    with zipfile.ZipFile(temp, "w") as z:
        for rel in files:
            p = ADDON / rel
            check(p.resolve().is_relative_to(ADDON) and not p.is_symlink() and
                  ".." not in Path(rel).parts and p.stat().st_size, "Bad path or empty file: " + rel)
            info = zipfile.ZipInfo("Wuber/" + rel, date_time=(2026, 12, 30, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            z.writestr(info, p.read_bytes())
    with zipfile.ZipFile(temp) as z:
        check(z.testzip() is None and len(z.namelist()) == len(files), "ZIP check failed")
    temp.replace(dest)
    print(dest.name, len(files), "files", hashlib.sha256(dest.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
