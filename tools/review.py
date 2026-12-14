"""Read-only local checks for the two exports and their source manifests."""
from pathlib import Path
import hashlib, json, struct
root = Path(__file__).resolve().parents[1]
def sha(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()
glb = (root/'game/art/skerries.glb').read_bytes()
length, kind = struct.unpack_from('<I4s', glb, 12)
assert kind == b'JSON'
assets = json.loads(glb[20:20+length])
names = {n['name'] for n in assets['meshes']}
assert {'Hero','PodCore','PodLive','PodOff','PodIris','StrutDrum','Pincer','Cycler','Rotor','Station','Medallion','Shield','Surge','Pulse','Spare'} <= names
assert names.isdisjoint({'Relay','Used','Brick'})
print(len(names), 'meshes, all essential models present')
for path in ('windows/Skerryvolt.exe', 'web/index.pck', 'web/index.html', 'web/title.png'):
    print(sha(root/path), path)
assert sha(root/'web/title.png') == sha(root/'game/art/wordmark.png')
assert 'Skerryvolt' in (root/'web/index.html').read_text('utf8')
assert (root/'game/art/k7.ico').read_bytes()[:6] == b'\0\0\1\0\6\0'
assert len(list((root/'web').iterdir())) == 12
assert all('ERROR:' not in (root/'work'/f'{job}.log').read_text('utf8', errors='replace') for job in ['startup','import','windows','web','world_tests','world_smoke','routes','coast_test','collection','resume'])
print("Export checks passed")
