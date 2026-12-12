#!/usr/bin/env python3
"""Package one runtime containing CPU fallback and, when build tools exist, CUDA.
No game, tests, simulations, downloads or runner dispatch. A failed optional
CUDA build must never overwrite or invalidate a good CPU payload.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from build_native_payload import is_x86_64_payload, source_digest

ROOT = Path(__file__).resolve().parents[1]
CUDA = ROOT / "experiments" / "cuda_core"
ARCH = "75-real;80-real;86-real;89-real;90-real;90-virtual"

def sha(data):
    return hashlib.sha256(data).hexdigest()

def verified(directory, cpu, *, cuda=False):
    manifest = json.loads((directory / "manifest.json").read_text(encoding="utf-8"))
    for field in ("engine", "platform", "native_sources_sha256"):
        if manifest.get(field) != cpu.get(field):
            raise ValueError(f"Payload mismatch: {field}")
    if not cuda and manifest.get("cuda_experimental"):
        raise ValueError("CPU payload expected")
    keys = ("core", "round", "round_cpu") if cuda else ("core", "round")
    for key in keys:
        data = (directory / (key + ".bin")).read_bytes()
        if sha(data) != manifest.get(key) or not is_x86_64_payload(data, cpu["platform"]):
            raise ValueError(f"Invalid module: {key}")
    if cuda and (not manifest.get("cuda_experimental") or
                 manifest.get("round_cpu") != cpu.get("round") or
                 manifest.get("core") != cpu.get("core") or
                 manifest.get("cuda_default_mode") != "auto" or
                 manifest.get("cuda_arch") != ARCH or
                 not isinstance(manifest.get("cuda_min_driver"), int) or
                 manifest["cuda_min_driver"] <= 0):
        raise ValueError("Invalid unified CUDA manifest")
    return manifest

def verified_wave(directory, manifest):
    """Reject missing/stale wave engines even if the native modules match."""
    record = json.loads((directory / "wave_manifest.json").read_text(encoding="utf-8"))
    source_hash = sha((ROOT / "scripts" / "match_simulator.gd").read_bytes())
    raw = (directory / "match_simulator_wave.txt").read_bytes()
    if (record.get("source_sha256") != source_hash or
            manifest.get("wave_source_sha256") != source_hash or
            record.get("wave_sha256") != sha(raw) or
            manifest.get("wave_sha256") != sha(raw) or
            (directory / "match_simulator_wave.gd").read_bytes() != raw):
        raise ValueError("CUDA wave engine does not match the current CPU source and payload")
    return raw


def find_nvcc():
    name = "nvcc.exe" if os.name == "nt" else "nvcc"
    # CMake's explicit compiler selection is authoritative. In particular,
    # hosted runners may already have a different CUDA Toolkit on PATH.
    explicit = os.environ.get("CUDACXX", "").strip()
    if explicit:
        candidate = Path(explicit.strip('"'))
        if candidate.is_file():
            return candidate.resolve()
        found = shutil.which(str(candidate))
        if found:
            return Path(found).resolve()
        raise ValueError(f"Configured CUDACXX does not exist: {explicit}")
    for key in ("CUDA_PATH", "CUDA_HOME"):
        if os.environ.get(key):
            candidate = Path(os.environ[key]) / "bin" / name
            if candidate.is_file():
                return candidate.resolve()
    found = shutil.which(name)
    return Path(found).resolve() if found else None

def compiler_path(nvcc, existing):
    # Preserve search order but remove repeated entries before invoking nvcc
    # and MSVC's batch helpers. Windows path comparisons are case-insensitive.
    entries = [str(nvcc.parent), *existing.split(os.pathsep)]
    result = []
    seen = set()
    for entry in entries:
        if not entry:
            continue
        key = os.path.normcase(os.path.normpath(entry.strip('"')))
        if key not in seen:
            seen.add(key)
            result.append(entry)
    return os.pathsep.join(result)

def atomic_write(path, data):
    temporary = path.with_name(path.name + ".stage")
    try:
        temporary.write_bytes(data)
        os.replace(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--cpu-payload", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--cache", type=Path, required=True)
    parser.add_argument("--wave-output", type=Path, help="Separate generated wave export directory")
    parser.add_argument("--require-cuda", action="store_true")
    parser.add_argument("--cpu-only", action="store_true")
    args = parser.parse_args()
    if args.cpu_only and args.require_cuda:
        parser.error("--cpu-only and --require-cuda cannot be combined")
    source = args.cpu_payload.resolve(strict=True)
    output = args.output.resolve()
    cache = args.cache.resolve()
    if len({source, output, cache}) != 3 or any(
        a in b.parents for a in (source, output, cache) for b in (source, output, cache) if a != b
    ):
        raise SystemExit("CPU source, export output and CUDA cache must be separate directories")
    wave_output = args.wave_output.resolve() if args.wave_output else None
    if wave_output and any(wave_output == p or wave_output in p.parents or p in wave_output.parents for p in (source, output, cache)):
        raise SystemExit("Wave output must be separate from native source/output/cache")
    cpu = json.loads((source / "manifest.json").read_text(encoding="utf-8"))
    verified(source, cpu)
    chosen = source
    chosen_manifest = cpu
    reason = "CPU-only requested" if args.cpu_only else "CUDA Toolkit or CMake missing"
    nvcc = None
    if not args.cpu_only:
        try:
            nvcc = find_nvcc()
        except (OSError, ValueError) as exc:
            reason = str(exc)
    # Do not require hardware on the builder, only an installed compiler.
    # Cache source identity, actual toolchain version, CPU binaries and ABI.
    if nvcc and shutil.which("cmake"):
        try:
            env = dict(os.environ)
            env["CUDACXX"] = str(nvcc)
            env["PATH"] = compiler_path(nvcc, env.get("PATH", ""))
            compiler = subprocess.check_output([str(nvcc), "--version"], text=True, timeout=30, env=env)
            cmake_version = subprocess.check_output(["cmake", "--version"], text=True, timeout=30, env=env)
            fingerprint = sha(json.dumps({
                "cpu": cpu, "cuda": source_digest(CUDA),
                "match": sha((ROOT / "scripts" / "match_simulator.gd").read_bytes()),
                "tool": sha(Path(__file__).read_bytes()), "nvcc": compiler,
                "nvcc_path": str(nvcc), "cmake": cmake_version, "arch": ARCH,
            }, sort_keys=True).encode())
            candidate = cache / fingerprint
            try:
                chosen_manifest = verified(candidate, cpu, cuda=True)
                verified_wave(candidate / "wave", chosen_manifest)
                chosen = candidate
                reason = "verified cached unified payload"
            except (OSError, ValueError, TypeError, KeyError):
                cache.mkdir(parents=True, exist_ok=True)
                with tempfile.TemporaryDirectory(prefix="cuda-package-", dir=cache) as tmp:
                    built = Path(tmp) / "payload"
                    subprocess.run([sys.executable, str(CUDA / "build_payload.py"),
                                    "--godot", str(args.godot.resolve(strict=True)),
                                    "--cpu-payload", str(source), "--output", str(built),
                                    "--arch", ARCH], cwd=ROOT, env=env, check=True, timeout=1200)
                    chosen_manifest = verified(built, cpu, cuda=True)
                    verified_wave(built / "wave", chosen_manifest)
                    if candidate.exists():
                        shutil.rmtree(candidate)
                    os.replace(built, candidate)
                    chosen = candidate
                    reason = "new unified payload"
        except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError) as exc:
            chosen, chosen_manifest = source, cpu
            reason = f"optional CUDA build unavailable: {exc}"
    if args.require_cuda and not chosen_manifest.get("cuda_experimental"):
        raise SystemExit(f"CUDA required, no unified payload: {reason}")
    output.mkdir(parents=True, exist_ok=True)
    # This directory is an export staging area, not the CPU compiler cache.
    # Manifest last; stale optional files are explicitly removed.
    for key in ("core", "round"):
        atomic_write(output / (key + ".bin"), (chosen / (key + ".bin")).read_bytes())
    if chosen_manifest.get("cuda_experimental"):
        atomic_write(output / "round_cpu.bin", (chosen / "round_cpu.bin").read_bytes())
    else:
        (output / "round_cpu.bin").unlink(missing_ok=True)
    if wave_output:
        wave_output.mkdir(parents=True, exist_ok=True)
        names = ("match_simulator_wave.gd", "match_simulator_wave.txt", "wave_manifest.json")
        if chosen_manifest.get("cuda_experimental"):
            verified_wave(chosen / "wave", chosen_manifest)
            for name in names:
                atomic_write(wave_output / name, (chosen / "wave" / name).read_bytes())
            verified_wave(wave_output, chosen_manifest)
        else:
            for name in names:
                (wave_output / name).unlink(missing_ok=True)
    atomic_write(output / "manifest.json", (chosen / "manifest.json").read_bytes())
    verified(output, cpu, cuda=bool(chosen_manifest.get("cuda_experimental")))
    print("NATIVE DISTRIBUTION:", "CUDA + CPU" if chosen_manifest.get("cuda_experimental") else "CPU", "-", reason)

if __name__ == "__main__":
    main()
