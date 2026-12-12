import gzip, json, hashlib, pathlib, sys
root=pathlib.Path(sys.argv[1]); root.mkdir(parents=True,exist_ok=True)
for ch in 'abc':
 d=root/'download'/('nr-game-'+ch*40);d.mkdir(parents=True,exist_ok=True)
 m={'commit':ch*40,'notes':'Test release '+ch,'files':{},'build_number':259+ord(ch)-ord('a'),'stable_number':520+ord(ch)-ord('a'),'built_at':'2026-12-10T05:20:02Z'}
 if ch=='a':
  m['news']=[{'id':f'2026-12-10-{i:02d}-qa','date':'2026-12-10','category':'Игра','title':f'Важное обновление {i}','body':'Короткое описание изменения для игрока.'} for i in range(1,8)]
  m['news'].append({'id':'2026-12-10-99-invalid','date':'2026-12-10','category':'Игра','title':'Internal commit message','body':'Internal details'})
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
m={'number':2,'attempt':1,'tag':'nr-launcher-build-2-1','commit':'d'*40,'size':len(b),'sha256':hashlib.sha256(b).hexdigest(),'product_major':3,'product_minor':1,'product_edition':'CUDA Edition'}
packed=gzip.compress(b,mtime=0);(d/'NextRoundLauncher.exe.gz').write_bytes(packed)
m.update(compressed_size=len(packed),compressed_sha256=hashlib.sha256(packed).hexdigest())
p=root/'download'/'nr-launcher-v1';p.mkdir(parents=True,exist_ok=True)
(p/'launcher-manifest.json').write_text(json.dumps(m))

# Legacy standalone pack and indexed releases, with shifted resource offsets.
import struct
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]))
from patch_index import index

def make_game(ch, resources, indexed):
    folder=root/'download'/('nr-game-'+ch*40)
    folder.mkdir(parents=True,exist_ok=True)
    pack=bytearray(112)
    entries=[]
    for i, payload in enumerate(resources):
        offset=len(pack)-112
        pack.extend(payload)
        entries.append((f"asset-{i}".encode()+b"\0",offset,payload))
        pack.extend(b"\0"*((-len(pack))%16))
    directory=len(pack)
    pack.extend(struct.pack("<I",len(entries)))
    for name,offset,payload in entries:
        pack.extend(struct.pack("<I",len(name))+name+struct.pack("<QQ16sI",offset,len(payload),hashlib.md5(payload).digest(),0))
    struct.pack_into("<4s5I2Q",pack,0,b"GDPC",4,4,7,2,2,112,directory)
    exe=b"MZ"+b"E"*(1048576-2)+bytes(pack)+struct.pack("<Q4s",len(pack),b"GDPC")
    m={"commit":ch*40,"channel":"windows-smoke-tested","files":{}}
    for name,payload in [("NextRound.exe",exe),("NextRound.pck",pack)]:
        (folder/name).write_bytes(payload)
        m["files"][name]={"size":len(payload),"sha256":hashlib.sha256(payload).hexdigest()}
    if indexed: m["patch_chunks"]=index(exe)
    (root/(ch+".json")).write_text(json.dumps(m))
    return folder,exe

resources=[b"A"*32768,b"B"*65536,b"C"*65536,b"D"*65536,b"E"*65536]
make_game("d",resources,False)
changed=[b"a"*49152,resources[1],b"c"*65536,resources[3],resources[4]]
folder,exe=make_game("e",changed,True)
make_game("f",changed,True)
(folder/"good.exe").write_bytes(exe)
bad=bytearray(exe)
bad[1048576+112+49152+65536+100]^=1
(folder/"NextRound.exe").write_bytes(bad)
