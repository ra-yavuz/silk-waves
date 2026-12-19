"""Build the local, architecture-specific Plasma wallpaper with a native spectrum texture."""
import json
import platform
from pathlib import Path
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

src = Path(__file__).resolve().parent
root = src.parent
out = root / 'dist'
out.mkdir(exist_ok=True)
version = json.loads((root / 'package/metadata.json').read_text())['KPlugin']['Version']
artifact = out / f'silk-waves-{version}-{platform.machine()}.zip'

with tempfile.TemporaryDirectory() as tmp:
    package = Path(tmp) / 'package'
    shutil.copytree(root / 'package', package, ignore=shutil.ignore_patterns('*.qmlc', '*.jsc'))
    ui = package / 'contents/ui'
    analysis = ui / 'analysis'
    analysis.mkdir()
    (analysis / 'qmldir').write_text('module SilkAnalysis\nplugin silk\n')
    subprocess.run([src / 'compile.sh', analysis / 'libsilk.so'], check=True)
    subprocess.run(['node', src / 'shaders.js', ui], check=True)
    for name in ['LiveWaves.qml', 'SpectrumScene.qml']:
        shutil.copy2(src / name, ui)
    main = ui / 'main.qml'
    template = main.read_text()
    assert template.count('SilkWaves {') == 1
    main.write_text(template.replace('SilkWaves {', 'LiveWaves {'))
    metadata = package / 'metadata.json'
    conf = json.loads(metadata.read_text())
    conf['KPlugin'].update(Version=version, Description='Three ribbons flow from left to right. Bass twists them, treble scatters sparks and voices open a blue arc.')
    metadata.write_text(json.dumps(conf, ensure_ascii=False, indent=2)+'\n')
    shutil.copy2(root / 'LICENSE', package)
    shutil.copy2(src / 'README.md', package)
    with ZipFile(artifact, 'w', compression=ZIP_DEFLATED) as archive:
        for filename in sorted(package.rglob('*')):
            if filename.is_file():
                archive.write(filename, filename.relative_to(package))
    check = Path(tmp)/'check'
    check.mkdir()
    subprocess.run(['kpackagetool6','--type','Plasma/Wallpaper','--packageroot',check,'--install',artifact],check=True)
    installed = check / conf['KPlugin']['Id']
    for filename in package.rglob('*'):
        if filename.is_file():
            assert filename.read_bytes() == (installed / filename.relative_to(package)).read_bytes()
print(artifact)
