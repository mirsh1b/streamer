#!/usr/bin/env python3
"""Build the two native modules with the exact Godot ABI; package as raw PCK data."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

ENGINE = "4.7.2.stable.official.ed1daf0bf"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot", required=True, type=Path)
    p.add_argument("--cxx", default="g++")
    p.add_argument("--platform", choices=("Linux", "Windows"), required=True)
    p.add_argument("--lto", action="store_true", help="Opt-in link-time optimization; validate target before distributing")
    p.add_argument("--output", type=Path, default=Path("generated/native_runtime"))
    p.add_argument("--source", type=Path, default=Path("experiments/native_core"))
    args = p.parse_args()
    godot = str(args.godot.resolve(strict=True))
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    if version != ENGINE:
        raise SystemExit(f"Unsupported Godot ABI: {version}")
    sources = args.source.resolve(strict=True)
    output = args.output.resolve()
    # Exact cache identity includes compiler, target, flags, builder and all native inputs.
    fingerprint = hashlib.sha256()
    for value in (ENGINE, args.platform, str(args.lto), subprocess.check_output([args.cxx, "--version"], text=True), subprocess.check_output([args.cxx, "-dumpmachine"], text=True)):
        fingerprint.update(value.encode() + b"\0")
    fingerprint.update(Path(__file__).read_bytes())
    for source in sorted(sources.rglob("*")):
        if source.is_file():
            fingerprint.update(source.relative_to(sources).as_posix().encode() + b"\0")
            fingerprint.update(hashlib.sha256(source.read_bytes()).digest())
    cache_key = fingerprint.hexdigest()
    try:
        cached = json.loads((output / "manifest.json").read_text(encoding="utf-8"))
        if cached.get("cache_key") == cache_key and cached.get("engine") == ENGINE and cached.get("platform") == args.platform:
            magic = b"MZ" if args.platform == "Windows" else b"\x7fELF"
            if all((data := (output / (name + ".bin")).read_bytes()).startswith(magic) and hashlib.sha256(data).hexdigest() == cached.get(name) for name in ("core", "round")):
                print("PASS verified cached native payload", args.platform, cache_key)
                return
    except (OSError, ValueError, TypeError, AttributeError):
        pass
    with tempfile.TemporaryDirectory(prefix="nr-native-build-") as temporary:
        temp = Path(temporary)
        subprocess.run([godot, "--headless", "--dump-gdextension-interface"], cwd=temp, check=True, timeout=30)
        header = temp / "gdextension_interface.h"
        if not header.is_file():
            raise SystemExit("Godot did not generate GDExtension ABI header")
        flags = ["-O3", "-std=c++17", "-march=x86-64", "-mtune=generic", "-shared", "-fno-fast-math", "-ffp-contract=off", "-Wall", "-Wextra", "-Werror", "-I", str(temp)]
        flags += ["-static", "-static-libgcc", "-static-libstdc++"] if args.platform == "Windows" else ["-fPIC"]
        if args.lto: flags.append("-flto")
        manifest = {"engine": ENGINE, "platform": args.platform, "cache_key": cache_key}
        payloads = {}
        for name in ("core", "round"):
            binary = temp / (name + (".dll" if args.platform == "Windows" else ".so"))
            subprocess.run([args.cxx, *flags, str(sources / ("native_" + name + ".cpp")), "-o", str(binary)], check=True, timeout=120)
            data = binary.read_bytes()
            magic = b"MZ" if args.platform == "Windows" else b"\x7fELF"
            if not data.startswith(magic):
                raise SystemExit(f"Incorrect native target: {name}")
            payloads[name] = data
            manifest[name] = hashlib.sha256(data).hexdigest()
        output.mkdir(parents=True, exist_ok=True)
        for name, data in payloads.items():
            (output / (name + ".bin")).write_bytes(data)
        # Publish manifest last, after both payloads are complete.
        (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print("PASS verified native payload", args.platform, ENGINE, manifest)


if __name__ == "__main__":
    main()
