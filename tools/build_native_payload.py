#!/usr/bin/env python3
"""Build the two native modules with the exact Godot ABI; package as raw PCK data."""
import argparse
import hashlib
import json
import struct
from pathlib import Path
import subprocess
import tempfile

SUPPORTED_ENGINE_PREFIXES = ("4.8.stable.official.6b1d9928d",)

def is_x86_64_payload(data, platform):
    """Check actual architecture, not merely ELF/PE magic."""
    if platform == "Linux":
        return (len(data) >= 64 and data[:6] == b"\x7fELF\x02\x01"
                and struct.unpack_from("<HH", data, 16) == (3, 62))
    if len(data) < 64 or data[:2] != b"MZ":
        return False
    pe = struct.unpack_from("<I", data, 60)[0]
    return (pe >= 64 and pe + 26 <= len(data) and data[pe:pe+4] == b"PE\0\0"
            and struct.unpack_from("<H", data, pe+4)[0] == 0x8664
            and struct.unpack_from("<H", data, pe+24)[0] == 0x20B)


def source_digest(sources):
    """Compiler-independent identity of the complete native source tree."""
    sources = Path(sources).resolve(strict=True)
    digest = hashlib.sha256()
    for path in sorted(sources.rglob("*"), key=lambda p: p.relative_to(sources).as_posix()):
        if path.is_file():
            digest.update(path.relative_to(sources).as_posix().encode("utf-8") + b"\0")
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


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
    engine = subprocess.check_output([godot, "--version"], text=True).strip()
    if not any(engine.startswith(prefix) for prefix in SUPPORTED_ENGINE_PREFIXES):
        raise SystemExit(f"Unsupported Godot ABI: {engine}")
    sources = args.source.resolve(strict=True)
    output = args.output.resolve()
    native_sources_sha256 = source_digest(sources)
    # Exact cache identity includes compiler, target, flags, builder and all native inputs.
    fingerprint = hashlib.sha256()
    for value in (engine, args.platform, str(args.lto), subprocess.check_output([args.cxx, "--version"], text=True), subprocess.check_output([args.cxx, "-dumpmachine"], text=True)):
        fingerprint.update(value.encode() + b"\0")
    fingerprint.update(Path(__file__).read_bytes())
    shared = fingerprint.copy()
    for source in sorted(sources.rglob("*")):
        if source.is_file() and source.relative_to(sources).as_posix() not in ("native_core.cpp", "native_round.cpp"):
            shared.update(source.relative_to(sources).as_posix().encode() + b"\0")
            shared.update(hashlib.sha256(source.read_bytes()).digest())
    module_keys = {}
    for name in ("core", "round"):
        module = shared.copy()
        module.update((sources / ("native_" + name + ".cpp")).read_bytes())
        module_keys[name] = module.hexdigest()
    cached = {}
    for source in sorted(sources.rglob("*")):
        if source.is_file():
            fingerprint.update(source.relative_to(sources).as_posix().encode() + b"\0")
            fingerprint.update(hashlib.sha256(source.read_bytes()).digest())
    cache_key = fingerprint.hexdigest()
    try:
        cached = json.loads((output / "manifest.json").read_text(encoding="utf-8"))
        if cached.get("cache_key") == cache_key and cached.get("engine") == engine and cached.get("platform") == args.platform and cached.get("native_sources_sha256") == native_sources_sha256:
            if all(is_x86_64_payload(data := (output / (name + ".bin")).read_bytes(), args.platform) and hashlib.sha256(data).hexdigest() == cached.get(name) for name in ("core", "round")):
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
        flags += ["-static", "-static-libgcc", "-static-libstdc++"] if args.platform == "Windows" else ["-fPIC", "-fvisibility=hidden"]
        if args.lto: flags.append("-flto")
        manifest = {"engine": engine, "platform": args.platform, "cache_key": cache_key, "module_keys": module_keys,
                    "native_sources_sha256": native_sources_sha256,
                    "optimization": "release-lto" if args.lto else "release",
                    "cpu_baseline": "x86-64", "cpu_dispatch": "runtime-avx2-or-scalar",
                    "floating_point": "strict-no-contract"}
        payloads = {}
        for name in ("core", "round"):
            binary = temp / (name + (".dll" if args.platform == "Windows" else ".so"))
            # Only reuse a module if neither its own source nor shared inputs changed.
            # Cross-inclusion of the other translation unit disables partial reuse.
            other = "round" if name == "core" else "core"
            source = sources / ("native_" + name + ".cpp")
            try:
                if isinstance(cached, dict) and cached.get("module_keys", {}).get(name) == module_keys[name] and not any(("native_" + other + ".cpp").encode() in p.read_bytes() for p in sources.rglob("*") if p.is_file()):
                    data = (output / (name + ".bin")).read_bytes()
                    if is_x86_64_payload(data, args.platform) and hashlib.sha256(data).hexdigest() == cached.get(name):
                        payloads[name] = data
                        manifest[name] = cached[name]
                        print("PASS reused native module", name)
                        continue
            except (OSError, ValueError, TypeError, AttributeError):
                pass
            subprocess.run([args.cxx, *flags, str(source), "-o", str(binary), *(["-ldl"] if args.platform == "Linux" and name == "core" else [])], check=True, timeout=120)
            data = binary.read_bytes()
            if not is_x86_64_payload(data, args.platform):
                raise SystemExit(f"Incorrect native target: {name}")
            payloads[name] = data
            manifest[name] = hashlib.sha256(data).hexdigest()
        if source_digest(sources) != native_sources_sha256:
            raise SystemExit("Native source tree changed during compilation; rebuild from a fixed revision")
        output.mkdir(parents=True, exist_ok=True)
        for name, data in payloads.items():
            (output / (name + ".bin")).write_bytes(data)
        # Publish manifest last, after both payloads are complete.
        (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print("PASS verified native payload", args.platform, engine, manifest)


if __name__ == "__main__":
    main()
