# Native round combat V3 (historical opt-in experiment)

**Legacy ABI note:** this isolated prototype intentionally remains pinned to the historical Godot 4.7.2 single-precision API fixture. It is excluded from the shipping project and is not part of the Godot 4.8 production migration. Do not use its runner or binaries to build the released game. The production simulator uses the current V4/Godot 4.8 path.

Linux x86_64 Godot 4.7.2, C++17 GDExtension. This directory is ignored by the normal Godot project. The shipping simulator remains untouched. `run.py` creates a disposable checkout, builds against the exact engine ABI, generates a reference-matched bridge and runs the tests with isolated user data. No compiled extension ships by default.

```sh
python3 experiments/native_round_v3/run.py --godot /path/to/Godot_v4.7.2-stable_linux.x86_64 --project . --logs /tmp/nr-round-v3
```

The native code implements all combat steps within a round: power, initial duels, retaliation, legacy and V3 assists, objective decisions, saving equipment, damage, headshots, economy payouts, KAST and pair ledgers. It also implements the ten-player purchase kernel, post-round form/morale/rating arithmetic, and a native WorkerThreadPool group API for independent round snapshots. Native round batches reject malformed input and aliased RNGs before any draw, and join before returning traces in input order. Each RNG belongs to a single match. Never call the batch API with a concurrently accessed RNG. No fast-math or floating-point contraction; Godot RNG and rating rounding remain authoritative.

The bridge still prepares match inputs, manages tactics, score rules, social incidents, event strings, per-match state publication and career/save settlement in GDScript. Full matches currently loop over native combat rounds with these GDScript callbacks; the native round-batch API is tested independently, not wired into the production LIVE path. A complete native match engine, persistent typed match state and full native match-batch API are future work. No reduction of rounds, participants, or events is permitted.

`patch_round.py` refuses a changed reference simulator, so review formula updates before re-running. Tests cover three balance versions, three overtime formats, MR15, human/NPC lobbies, pro matches, varied tactics and buys, chemistry, sabotage, complete result equality, RNG state and numerical player state. Full matches are additionally checked via worker pool, plus native round batch order/invalid-input checks. Headless measurements are not day-skip or Windows release benchmarks.

Reference tested locally: match_simulator.gd Git blob fabb78d990cc3d989a1d321ab3c0db54dd3cae5a; ranked_match_model.gd blob 69b52c4f4ab5672c6b261bbe98cd4f20dc122067. The rest of the checkout originated from Linux build 82 with selected updated dependencies; a complete current-main run is still required.

## CPU portability and batch optimization

Shared dispatch in `../native_core/cpu_dispatch.inc` keeps a generic x86-64 binary and uses AVX2 only for independent finite checks. Set `NR_NATIVE_FORCE_SCALAR=1` to exercise the old-CPU path. The native batch validates all immutable inputs and unique RNG IDs before worker execution, avoids duplicate numeric validation, uses cache-line-aligned per-job traces and success flags, and reserves exactly the required result capacity. Worker request 0 selects a budget from detected logical CPUs, Linux affinity and common cgroup v2 quota, reserving one CPU and avoiding excessive fan-out; explicit requests 1–128 remain capped by the job count and Godot's pool.

The isolated runner supports `--optimization portable|lto|pgo` (PGO uses atomic profile counters and fresh training) and compares the full match suite in both auto and scalar modes plus 128-room round batches. The CI checkout is pinned to the historical V3 reference because current main uses V4. This experiment is not the shipping LIVE batch path; no claim of equivalent day-skip or old physical Xeon performance is made.
