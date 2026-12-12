#!/usr/bin/env python3
"""Build a separate, local experimental Godot CUDA payload. Never invokes CI,
game simulation, or tests. Does not overwrite an existing payload directory.
"""
import argparse
import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
sys.path.insert(0, str(REPO / "tools"))
from build_native_payload import SUPPORTED_ENGINE_PREFIXES, is_x86_64_payload, source_digest
from generate_wave import generate
from generate_combat import generate as generate_device

def sha(data):
    return hashlib.sha256(data).hexdigest()

def cmake_environment(target):
    """Reuse an initialized MSVC x64 shell; never run vcvars twice via nvcc."""
    env = os.environ.copy()
    if target != "Windows":
        return env
    host = env.get("CUDAHOSTCXX", "").strip('"') or shutil.which("cl.exe", path=env.get("PATH"))
    initialized = (host and Path(host).is_file()
                   and env.get("VSCMD_ARG_TGT_ARCH", "").lower() in ("x64", "amd64")
                   and env.get("INCLUDE") and env.get("LIB"))
    if initialized:
        # CMake/Ninja can turn -ccbin into an 8.3 path. nvcc's local-env
        # validation compares that spelling with cl.exe on PATH and fails
        # even when both refer to the identical compiler. Use the already
        # initialized host environment as the single source of truth.
        host = Path(host).resolve()
        env["CXX"] = str(host)
        env.pop("CUDAHOSTCXX", None)
        flags = env.get("NVCC_PREPEND_FLAGS", "").strip()
        if "--use-local-env" not in flags.split():
            env["NVCC_PREPEND_FLAGS"] = (flags + " --use-local-env").strip()
        entries = []
        seen = set()
        for entry in [str(host.parent), *env.get("PATH", "").split(os.pathsep)]:
            if not entry:
                continue
            key = os.path.normcase(os.path.normpath(entry.strip('"')))
            if key not in seen:
                seen.add(key)
                entries.append(entry)
        env["PATH"] = os.pathsep.join(entries)
        print("CUDA compiler: initialized MSVC x64; reusing local environment "
              f"(PATH length {len(env['PATH'])})", flush=True)
    return env


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--cpu-payload", type=Path, required=True, help="CPU payload from the same commit")
    parser.add_argument("--output", type=Path, required=True, help="New separate payload directory")
    parser.add_argument("--project", type=Path, default=REPO)
    parser.add_argument("--arch", default="75-real;80-real;86-real;89-real;90-real;90-virtual")
    parser.add_argument("--qualified", action="store_true", help="Only after approved exact parity and performance qualification")
    parser.add_argument("--activate-experimental", action="store_true", help="Compatibility alias; automatic device detection is now the default")
    parser.add_argument("--default-off", action="store_true", help="Disable automatic GPU activation for this package")
    args = parser.parse_args()
    godot = str(args.godot.resolve(strict=True))
    project = args.project.resolve(strict=True)
    output = args.output.resolve()
    if output.exists():
        raise SystemExit("Output already exists; choose a fresh directory")
    if platform.system() not in ("Windows", "Linux") or platform.machine().lower() not in ("amd64", "x86_64"):
        raise SystemExit("Local CUDA payload requires Windows/Linux x86-64")
    target = platform.system()
    engine = subprocess.check_output([godot, "--version"], text=True).strip()
    if not any(engine.startswith(p) for p in SUPPORTED_ENGINE_PREFIXES):
        raise SystemExit(f"Unsupported Godot ABI: {engine}")
    cpu = args.cpu_payload.resolve(strict=True)
    manifest = json.loads((cpu / "manifest.json").read_text(encoding="utf-8"))
    if manifest.get("engine") != engine or manifest.get("platform") != target:
        raise SystemExit("CPU payload engine/platform mismatch")
    if manifest.get("cuda_experimental"):
        raise SystemExit("Use the original CPU-only payload, not a CUDA payload")
    expected = source_digest(REPO / "experiments/native_core")
    if manifest.get("native_sources_sha256") != expected:
        raise SystemExit("CPU source fingerprint mismatch; rebuild CPU modules from this revision")
    if source_digest(project / "experiments/native_core") != expected:
        raise SystemExit("Target project native source fingerprint mismatch")
    core = (cpu / "core.bin").read_bytes()
    cpu_round = (cpu / "round.bin").read_bytes()
    for name, data in (("core", core), ("round", cpu_round)):
        if not is_x86_64_payload(data, target) or sha(data) != manifest.get(name):
            raise SystemExit(f"Invalid CPU payload {name}")
    source = project / "scripts/match_simulator.gd"
    raw = source.read_bytes()
    wave_source = generate(raw.decode("utf-8"))
    with tempfile.TemporaryDirectory(prefix="nr-cuda-payload-") as tmp:
        tmp = Path(tmp)
        # Fail on source drift before invoking the toolchain.
        generate_device(REPO / "experiments/native_core", tmp / "generated_combat.cuh", tmp / "generated_validation.cuh")
        subprocess.run([godot, "--headless", "--dump-gdextension-interface"], cwd=tmp, check=True, timeout=30)
        if not (tmp / "gdextension_interface.h").is_file():
            raise SystemExit("Godot did not generate the required header")
        build = tmp / "build"
        env = cmake_environment(target)
        subprocess.run(["cmake", "-S", str(HERE), "-B", str(build),
                        "-DCMAKE_BUILD_TYPE=Release",
                        f"-DCMAKE_CUDA_ARCHITECTURES={args.arch}",
                        f"-DNR_GODOT_ABI_INCLUDE_DIR={tmp}",
                        f"-DNR_CUDA_QUALIFIED={'ON' if args.qualified else 'OFF'}"], check=True, env=env)
        compiler_files = list(build.glob("CMakeFiles/*/CMakeCUDACompiler.cmake"))
        versions = set()
        for config in compiler_files:
            match = re.search(r'set\(CMAKE_CUDA_COMPILER_VERSION "([0-9]+)\.([0-9]+)(?:\.[0-9]+)?"\)', config.read_text(encoding="utf-8"))
            if match:
                versions.add(int(match[1])*1000 + int(match[2])*10)
        if len(versions) != 1:
            raise SystemExit("Cannot determine the actual CUDA compiler/driver version")
        min_driver = versions.pop()
        subprocess.run(["cmake", "--build", str(build), "--target", "nr_round", "--config", "Release"], check=True, env=env)
        name = "nr_round.dll" if target == "Windows" else "nr_round.so"
        matches = list(build.rglob(name))
        if len(matches) != 1:
            raise SystemExit(f"Expected exactly one {name}; found {matches}")
        round_data = matches[0].read_bytes()
        if not is_x86_64_payload(round_data, target):
            raise SystemExit("Invalid CUDA payload architecture")
    if source_digest(REPO / "experiments/native_core") != expected or source_digest(project / "experiments/native_core") != expected or source.read_bytes() != raw:
        raise SystemExit("Sources changed during CUDA compilation; rebuild from a fixed revision")
    # Keep ordinary build cache keys out of the experimental manifest.
    for key in ("cache_key", "module_keys"):
        manifest.pop(key, None)
    manifest.update(round=sha(round_data), round_cpu=sha(cpu_round), cuda_experimental=True,
                    cuda_qualified=args.qualified, cuda_arch=args.arch,
                    cuda_min_driver=min_driver,
                    cuda_default_mode="off" if args.default_off else "auto",
                    wave_source_sha256=sha(raw), wave_sha256=sha(wave_source.encode("utf-8")))
    output.mkdir(parents=True, exist_ok=False)
    (output / "core.bin").write_bytes(core)
    (output / "round.bin").write_bytes(round_data)
    (output / "round_cpu.bin").write_bytes(cpu_round)
    # Generate the source-only engine and its integrity record separately.
    wave = output / "wave"
    wave.mkdir()
    gd = wave / "match_simulator_wave.gd"
    gd.write_text(wave_source, encoding="utf-8", newline="\n")
    # Raw UTF-8 companion survives Godot export, where .gd becomes .gdc.
    (wave / "match_simulator_wave.txt").write_bytes(gd.read_bytes())
    (wave / "wave_manifest.json").write_text(json.dumps({
        "source_sha256": sha(raw), "wave_sha256": sha(gd.read_bytes())
    }, indent=2)+"\n", encoding="utf-8")
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2)+"\n", encoding="utf-8")
    print("Experimental payload built:", output)
    print("No game or simulation was run. Qualification is not a build result.")

if __name__ == "__main__":
    main()
