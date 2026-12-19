"""Check package references, settings and public release links without running Plasma."""
from pathlib import Path
from xml.etree import ElementTree
import json
import re

root = Path(__file__).resolve().parent
package = root / "package"
ui = package / "contents/ui"
metadata = json.loads((package / "metadata.json").read_text())
plugin = metadata["KPlugin"]
assert metadata["KPackageStructure"] == "Plasma/Wallpaper"
assert plugin["License"] == "MIT" and (package / "LICENSE").read_bytes() == (root / "LICENSE").read_bytes()
controls = (ui / "config.qml").read_text()
main = (ui / "main.qml").read_text()
settings = ElementTree.parse(package / "contents/config/main.xml")
entries = {e.get("name"): e for e in settings.iterfind(".//{*}entry")}
assert set(entries) == set(re.findall(r"property alias cfg_(\w+)", controls))
assert set(entries) == set(re.findall(r"configuration\?\.(\w+)", main))
assert entries["MicrophoneEnabled"].findtext("{*}default") == "false"
for name, entry in entries.items():
    if entry.get("type") == "Int":
        low, default, high = [int(entry.findtext("{*}" + k)) for k in ("min", "default", "max")]
        assert low <= default <= high, name
scene = (ui / "SilkWaves.qml").read_text()
for asset in re.findall(r'"([\w.]+\.(?:qml|qsb))"', scene):
    assert (ui / asset).stat().st_size > 0, asset
    if asset.endswith(".qsb"):
        assert (root / "shaders" / asset[:-4]).is_file(), asset
page = (root / "docs/index.html").read_text()
for asset in re.findall(r'(?:src|poster)="([^"]+)"', page):
    assert (root / "docs" / asset).stat().st_size > 0, asset
version = plugin["Version"]
release = f"/releases/download/v{version}/silk-waves-{version}.zip"
native = release.replace(".zip", "-x86_64.zip")
for text in [page, (root / "README.md").read_text()]:
    assert release in text and native in text
spectrum = root / "spectrum"
assert (spectrum / "compile.sh").stat().st_mode & 0o111
assert (spectrum / "Spectrum.cpp").stat().st_size
scene = (spectrum / "SpectrumScene.qml").read_text()
for shader in re.findall(r'"([\w.]+)\.qsb"', scene):
    assert (spectrum / shader).is_file() or (ui / (shader + ".qsb")).is_file(), shader
print(f"Verified Silk Waves {version} package references and controls.")
