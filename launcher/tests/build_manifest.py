import gzip, hashlib, json, os, pathlib, re, shutil, sys
d=pathlib.Path(sys.argv[1])
p=d/"NextRoundLauncher.exe"
with p.open("rb") as f: digest=hashlib.file_digest(f,"sha256").hexdigest()
number=int(os.environ["GITHUB_RUN_NUMBER"]);attempt=int(os.environ["GITHUB_RUN_ATTEMPT"])
project=pathlib.Path(__file__).resolve().parents[1]/"app"/"project.godot"
version=re.search(r'^config/version="([1-9][0-9]{0,2})\.[0-9]+"
packed=d/"NextRoundLauncher.exe.gz"
with p.open("rb") as src, packed.open("wb") as dst:
    with gzip.GzipFile(filename="",mode="wb",fileobj=dst,compresslevel=6,mtime=0) as out:
        shutil.copyfileobj(src,out)
with packed.open("rb") as f: compressed_digest=hashlib.file_digest(f,"sha256").hexdigest()
if packed.stat().st_size <= p.stat().st_size:
    m.update(compressed_size=packed.stat().st_size,compressed_sha256=compressed_digest)
(d/"launcher-manifest.json").write_text(json.dumps(m),encoding="utf-8")
,project.read_text(encoding="utf-8"),re.M)
if not version:
    raise ValueError("Launcher project must declare a product version")
m={"number":number,"attempt":attempt,"tag":f"nr-launcher-build-{number}-{attempt}","commit":os.environ["GITHUB_SHA"],"size":p.stat().st_size,"sha256":digest,"product_major":int(version.group(1))}
packed=d/"NextRoundLauncher.exe.gz"
with p.open("rb") as src, packed.open("wb") as dst:
    with gzip.GzipFile(filename="",mode="wb",fileobj=dst,compresslevel=6,mtime=0) as out:
        shutil.copyfileobj(src,out)
with packed.open("rb") as f: compressed_digest=hashlib.file_digest(f,"sha256").hexdigest()
if packed.stat().st_size <= p.stat().st_size:
    m.update(compressed_size=packed.stat().st_size,compressed_sha256=compressed_digest)
(d/"launcher-manifest.json").write_text(json.dumps(m),encoding="utf-8")
