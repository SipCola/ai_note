"""Keep the upload folder compressed without requiring hosting configuration."""
from pathlib import Path
import gzip
import json
import re
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
WEB = ROOT / 'web'
CACHE = ROOT / '.godot' / 'web-runtime'
CACHE.mkdir(parents=True, exist_ok=True)
manifest = {}
for name in ('index.wasm', 'index.pck'):
    source = WEB / name
    packed = WEB / (name + '.gz')
    if source.exists():
        raw = source.read_bytes()
        shutil.copy2(source, CACHE / name)
    elif packed.exists():
        raw = gzip.decompress(packed.read_bytes())
    else:
        raise SystemExit(f'Missing Web resource: {name}')
    data = gzip.compress(raw, compresslevel=9, mtime=0)
    packed.write_bytes(data)
    manifest[name] = {'size': len(raw), 'compressed': len(data)}
    if source.exists():
        source.unlink()

for name in ('compressed_loader.js',):
    shutil.copy2(ROOT / 'tools' / name, WEB / name)
shutil.copy2(ROOT / 'tools/vendor/pako_inflate.js', WEB / 'pako_inflate.js')
shutil.copy2(ROOT / 'tools/vendor/pako-LICENSE.txt', WEB / 'pako-LICENSE.txt')
(WEB / 'compressed_assets.js').write_text(
    'window.SwordCompressedAssets=' + json.dumps(manifest, separators=(',', ':')) + ';\n',
    encoding='utf-8',
)

html_path = WEB / 'index.html'
html = html_path.read_text(encoding='utf-8')
config_match = re.search(r'const GODOT_CONFIG = (\{[^\n]+\});', html)
if not config_match:
    raise SystemExit('Missing Godot Web configuration')
config = json.loads(config_match.group(1))
config['fileSizes'] = {name: item['size'] for name, item in manifest.items()}
html = html[:config_match.start(1)] + json.dumps(config, separators=(',', ':')) + html[config_match.end(1):]
html = re.sub(r'<!-- Sword compressed assets -->.*?<!-- /Sword compressed assets -->\s*', '', html, flags=re.S)
scripts = '''<!-- Sword compressed assets -->
<script src="./compressed_assets.js"></script>
<script src="./compressed_loader.js"></script>
<!-- /Sword compressed assets -->
'''
html = html.replace('</head>', scripts + '</head>', 1)
html_path.write_text(html, encoding='utf-8')

archive = ROOT / '.godot' / 'SwordStory-web.zip'
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=9) as package:
    for path in sorted(WEB.iterdir()):
        if path.is_file() and not path.name.startswith('.'):
            package.write(path, path.name)

size = sum(path.stat().st_size for path in WEB.iterdir() if path.is_file())
for name, item in manifest.items():
    print(f'{name}: {item["size"]:,} -> {item["compressed"]:,} bytes')
print(f'Web upload folder: {size:,} bytes')
print(f'Upload ZIP: {archive} ({archive.stat().st_size:,} bytes)')
