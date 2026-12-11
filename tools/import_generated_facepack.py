"""Import a generated facepack ZIP without replacing existing NPC artwork."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import zipfile


def blob_sha(data):
    return hashlib.sha1(b"blob " + str(len(data)).encode("ascii") + b"\0" + data).hexdigest()


def catalog(root):
    source = (root / "scripts/npc_nicknames.gd").read_text(encoding="utf-8")
    names = json.loads("[" + re.search(r"const NAMES = \[([\s\S]*?)\]", source)[1].strip().rstrip(",") + "]")
    return {f"npc_{i:04d}": name for i, name in enumerate(names)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--repo", type=Path, default=Path.cwd())
    parser.add_argument("--apply", action="store_true", help="Write assets and manifest; default is dry run")
    args = parser.parse_args()
    root = args.repo.resolve()
    folder = root / "assets/facepack"
    manifest_path = folder / "manifest.json"
    original = manifest_path.read_bytes()
    manifest = json.loads(original)
    names = catalog(root)
    entries = manifest["portraits"]
    known = {row["id"] for row in entries}
    if len(known) != len(entries):
        raise ValueError("Duplicate IDs in current manifest")
    hashes = {blob_sha(p.read_bytes()) for p in folder.glob("npc_*.webp")}
    pending = []
    with zipfile.ZipFile(args.archive) as z:
        rows = json.loads(z.read("manifest_additions.json"))
        batch_ids = set()
        for row in rows:
            npc = row["id"]
            if not re.fullmatch(r"npc_[0-9]{4,6}", npc) or names.get(npc) != row["name"] or npc in batch_ids:
                raise ValueError(f"Invalid or changed catalog identity: {npc}")
            batch_ids.add(npc)
            if npc in known or (folder / (npc + ".webp")).exists():
                print("SKIP existing", npc)
                continue
            info = z.getinfo("assets/facepack/" + npc + ".webp")
            if info.file_size > 1_000_000:
                raise ValueError(f"Oversized portrait: {npc}")
            data = z.read(info)
            sha = blob_sha(data)
            if len(data) < 16 or data[:4] != b"RIFF" or data[8:12] != b"WEBP" or sha != row["git_blob"]:
                raise ValueError(f"Invalid portrait or SHA mismatch: {npc}")
            if sha in hashes:
                print("SKIP duplicate artwork", npc)
                continue
            hashes.add(sha)
            pending.append((row, data))
    print(f"{len(pending)} new portraits; {len(rows)-len(pending)} skipped")
    if not args.apply or not pending:
        return
    if manifest_path.read_bytes() != original:
        raise RuntimeError("Manifest changed during import; rerun against the latest checkout")
    written = []
    try:
        for row, data in pending:
            target = folder / (row["id"] + ".webp")
            with target.open("xb") as out:
                written.append(target)
                out.write(data)
        if manifest_path.read_bytes() != original:
            raise RuntimeError("Manifest changed during import; rerun")
        entries.extend(row for row, _ in pending)
        entries.sort(key=lambda row: row["id"])
        manifest["count"] = len(entries)
        temporary = folder / ".generated_manifest.tmp"
        with temporary.open("x", encoding="utf-8") as out:
            out.write(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
        try:
            temporary.replace(manifest_path)
        finally:
            temporary.unlink(missing_ok=True)
    except BaseException:
        for target in written:
            target.unlink(missing_ok=True)
        raise
    print("Imported. Review git diff and stage the new WebP files and manifest.")


if __name__ == "__main__":
    main()
