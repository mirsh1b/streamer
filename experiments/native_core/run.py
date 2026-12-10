#!/usr/bin/env python3
"""Build a Linux x86_64 Godot 4.7.2 native experiment, without editing the game."""
import argparse
import os
import platform
from pathlib import Path
import shutil
import subprocess
import tempfile

here = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--godot", type=Path, required=True)
parser.add_argument("--cxx", default="g++")
parser.add_argument("--solver", type=Path, default=here.parents[1] / "scripts" / "npc_parties.gd")
parser.add_argument("--output", type=Path, help="New directory for the verified Linux library and descriptor")
args = parser.parse_args()
if platform.system() != "Linux" or platform.machine() != "x86_64":
    parser.error("Only Linux x86_64 has been verified.")
godot = str(args.godot.resolve(strict=True))
version = subprocess.check_output([godot, "--version"], text=True).strip()
if version != "4.7.2.stable.official.ed1daf0bf":
    parser.error("Unverified ABI: " + version)
solver = args.solver.read_text(encoding="utf-8")
solver = solver[solver.index("static func balance("):]
env = dict(os.environ, GODOT_SILENCE_ROOT_WARNING="1")
with tempfile.TemporaryDirectory(prefix="nr-native-core-") as temp:
    root = Path(temp)
    project = root / "project"
    project.mkdir()
    subprocess.run([godot, "--headless", "--dump-gdextension-interface"], cwd=root, env=env, check=True, timeout=30)
    subprocess.run([args.cxx, "-O3", "-std=c++17", "-fPIC", "-shared", "-fno-fast-math", "-ffp-contract=off", "-Wall", "-Wextra", "-Werror", "-I", str(root), str(here / "native_core.cpp"), "-o", str(project / "libnative_core.so")], check=True, timeout=60)
    (project / "project.godot").write_text('config_version=5\n[application]\nconfig/name="NativeCoreTest"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    (project / "balance.gd").write_text("extends RefCounted\n" + solver, encoding="utf-8")
    (project / "native.gdextension").write_text('[configuration]\nentry_symbol="nr_native_core_init"\ncompatibility_minimum="4.7"\n[libraries]\nlinux.x86_64="res://libnative_core.so"\n')
    (project / ".godot").mkdir()
    (project / ".godot/extension_list.cfg").write_text("res://native.gdextension\n")
    shutil.copyfile(here / "test.gd.txt", project / "test.gd")
    env["XDG_DATA_HOME"] = str(root / "user")
    result = subprocess.run([godot, "--headless", "--path", str(project), "--script", "res://test.gd"], env=env, capture_output=True, text=True, timeout=90)
    print(result.stdout, end="")
    print(result.stderr, end="")
    if result.returncode or "PASS invalid inputs; native core complete" not in result.stdout or "ERROR:" in result.stderr or "SCRIPT ERROR" in result.stdout:
        raise SystemExit("Native regression failed")
    if args.output is not None:
        args.output.mkdir(parents=True, exist_ok=False)
        shutil.copyfile(project / "libnative_core.so", args.output / "libnative_core.so")
        shutil.copyfile(project / "native.gdextension", args.output / "native_core.gdextension")
        print("Verified experiment exported to", args.output)
