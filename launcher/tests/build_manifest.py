import hashlib, json, os, pathlib, sys
d=pathlib.Path(sys.argv[1])
p=d/"NextRoundLauncher.exe"
with p.open("rb") as f: digest=hashlib.file_digest(f,"sha256").hexdigest()
number=int(os.environ["GITHUB_RUN_NUMBER"]);attempt=int(os.environ["GITHUB_RUN_ATTEMPT"])
m={"number":number,"attempt":attempt,"tag":f"nr-launcher-build-{number}-{attempt}","commit":os.environ["GITHUB_SHA"],"size":p.stat().st_size,"sha256":digest}
(d/"launcher-manifest.json").write_text(json.dumps(m),encoding="utf-8")
