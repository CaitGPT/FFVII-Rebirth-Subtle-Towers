"""Build the release zip from the tested build output and print its hash and contents.

usage: python -I tools/make_release.py <version> <package dir> <out dir>
The package dir is Build\\nobeam\\Package; each file's hash must match its manifest.json.
"""
import hashlib, json, sys, zipfile
from pathlib import Path

version, pkg, out = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
repo = Path(__file__).resolve().parent.parent
manifest = json.loads((pkg / "manifest.json").read_text(encoding="utf-8-sig"))
files = []
for f in manifest["Files"]:
    data = (pkg / f["Name"]).read_bytes()
    if hashlib.sha256(data).hexdigest().upper() != f["SHA256"].upper() or len(data) != f["Length"]:
        raise SystemExit(f"{f['Name']} differs from its manifest")
    files.append((pkg / f["Name"], "End/Content/Paks/~mods/" + f["Name"]))
files.append((repo / "tools" / "release-README.txt", "README.txt"))
files.append((repo / "LICENSE", "LICENSE.txt"))
out.mkdir(parents=True, exist_ok=True)
zpath = out / f"SubtleTowers-v{version}.zip"
with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
    for src, arc in files:
        z.write(src, arc)
print(zpath, hashlib.sha256(zpath.read_bytes()).hexdigest(), zpath.stat().st_size)
for info in zipfile.ZipFile(zpath).infolist():
    print(" ", info.file_size, info.filename)
