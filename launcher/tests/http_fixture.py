import gzip, json, hashlib, pathlib, sys
root=pathlib.Path(sys.argv[1]); root.mkdir(parents=True,exist_ok=True)
for ch in 'abc':
 d=root/'download'/('nr-game-'+ch*40);d.mkdir(parents=True,exist_ok=True)
 m={'commit':ch*40,'notes':'Test release '+ch,'files':{}}
 for n in ('NextRound.exe','NextRound.pck'):
  b=(('a' if n=='NextRound.exe' and ch=='b' else ch)+n).encode()
  if ch=='b' and n=='NextRound.pck': b=b*800000
  if not (ch=='b' and n=='NextRound.exe'): (d/n).write_bytes(b if ch!='c' or n!='NextRound.pck' else b'corrupt')
  m['files'][n]={'size':len(b),'sha256':hashlib.sha256(b).hexdigest()}
 (root/(ch+'.json')).write_text(json.dumps(m))
(root/'latest/download').mkdir(parents=True,exist_ok=True)
(root/'latest/download/manifest.json').write_bytes((root/'a.json').read_bytes())

# Separate launcher release pointer, immutable build asset.
d=root/'download'/'nr-launcher-build-2-1';d.mkdir(parents=True,exist_ok=True)
b=b'new launcher fixture'*4096;(d/'NextRoundLauncher.exe').write_bytes(b)
m={'number':2,'attempt':1,'tag':'nr-launcher-build-2-1','commit':'d'*40,'size':len(b),'sha256':hashlib.sha256(b).hexdigest()}
packed=gzip.compress(b,mtime=0);(d/'NextRoundLauncher.exe.gz').write_bytes(packed)
m.update(compressed_size=len(packed),compressed_sha256=hashlib.sha256(packed).hexdigest())
p=root/'download'/'nr-launcher-v1';p.mkdir(parents=True,exist_ok=True)
(p/'launcher-manifest.json').write_text(json.dumps(m))
