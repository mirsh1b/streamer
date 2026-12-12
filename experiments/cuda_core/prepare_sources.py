#!/usr/bin/env python3
"""Prepare exact CUDA and wave sources without CUDA, Godot or simulation."""
import argparse
import hashlib
import json
import tempfile
from pathlib import Path
from generate_combat import generate as device
from generate_wave import generate as wave

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root = args.project.resolve(strict=True)
    native = root / "experiments/native_core"
    source = root / "scripts/match_simulator.gd"
    inputs = [native / name for name in ("native_round.cpp", "dm_combat.inc", "trace_validation.inc")]
    inputs.append(source)
    inputs.extend(Path(__file__).resolve().parent / name for name in ("generate_combat.py", "generate_wave.py", "prepare_sources.py"))
    hashes = [sha(path) for path in inputs]
    raw = source.read_bytes()
    output = args.output.resolve()
    if output.exists():
        raise SystemExit("Output already exists; choose a fresh directory")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".cuda-prepare-", dir=output.parent) as tmp:
        stage = Path(tmp) / "prepared"
        stage.mkdir()
        device(native, stage / "generated_combat.cuh", stage / "generated_validation.cuh")
        gd = stage / "match_simulator_wave.gd"
        gd.write_text(wave(raw.decode("utf-8")), encoding="utf-8", newline="\n")
        if hashlib.sha256(raw).hexdigest() != hashes[3] or [sha(path) for path in inputs] != hashes:
            raise SystemExit("Source changed during preparation")
        manifest = {
            "status": "source-preparation-only",
            "source_sha256": hashes[3],
            "wave_sha256": sha(gd),
            "inputs": {path.name: digest for path, digest in zip(inputs, hashes)},
            "outputs": {path.name: sha(path) for path in sorted(stage.iterdir())},
        }
        (stage / "preparation_manifest.json").write_text(json.dumps(manifest, indent=2)+"\n", encoding="utf-8")
        if output.exists():
            raise SystemExit("Output already exists; choose a fresh directory")
        stage.rename(output)
    print("Source preparation complete:", output)
    print("No compilation, game execution, tests, or qualification.")

if __name__ == "__main__":
    main()
