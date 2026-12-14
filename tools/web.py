"""Finish a single-threaded Godot export without bundling the development tree."""
from pathlib import Path
import json,re,shutil
root=Path(__file__).resolve().parents[1]
folder=root/'web'
page=folder/'index.html'
cfg=re.search(r'const (?:GODOT_CONFIG|config)\s*=\s*(\{.*?\});',page.read_text(encoding='utf-8')).group(1)
cfg=json.loads(cfg)
for filename,size in cfg['fileSizes'].items():assert (folder/filename).stat().st_size==size
assert not cfg["args"] and not cfg["ensureCrossOriginIsolationHeaders"]
shell=(root/'tools/shell.html').read_text(encoding='utf-8')
page.write_text(shell.replace('/*ENGINE_CONFIG*/',json.dumps(cfg,separators=(',',':'))),encoding='utf-8')
shutil.copyfile(root/'game/art/wordmark.png',folder/'title.png')
shutil.copyfile(root/'windows/Godot-licenses.txt',folder/'Godot-licenses.txt')
metadata={
    "framework":None, "buildCommand":"","installCommand":"",
    "headers":[
        {"source":"/(.*)","headers":[{"key":"X-Robots-Tag","value":"noindex, nofollow, noarchive"},{"key":"Referrer-Policy","value":"no-referrer"},{"key":"X-Content-Type-Options","value":"nosniff"}]},
        {"source":"/index.wasm","headers":[{"key":"Content-Type","value":"application/wasm"}]},
        {"source":"/index.pck","headers":[{"key":"Content-Type","value":"application/octet-stream"}]}
    ]}
(folder/"vercel.json").write_text(json.dumps(metadata,indent=2),encoding="utf-8")
expected={'index.js','index.pck','index.wasm','index.html','index.png','index.apple-touch-icon.png','index.icon.png','index.audio.position.worklet.js','index.audio.worklet.js','Godot-licenses.txt','vercel.json','title.png'}
assert {f.name for f in folder.iterdir() if f.name not in ('.vercel','.gitignore')}==expected, 'Unknown content in staging folder'
print('Verified browser package:',len(expected),'files,',sum((folder/name).stat().st_size for name in expected),'bytes')
