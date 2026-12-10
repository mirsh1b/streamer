# Native round combat V3 (opt-in experiment)

Linux x86_64 Godot 4.7.2, C++17 GDExtension. This directory is ignored by the normal Godot project. The shipping simulator remains untouched. `run.py` creates a disposable checkout, builds against the exact engine ABI, generates a reference-matched bridge and runs the tests with isolated user data. No compiled extension ships by default.

```sh
python3 experiments/native_round_v3/run.py --godot /path/to/Godot_v4.7.2-stable_linux.x86_64 --project . --logs /tmp/nr-round-v3
```

The native code implements all combat steps within a round: power, initial duels, retaliation, legacy and V3 assists, objective decisions, saving equipment, damage, headshots, economy payouts, KAST and pair ledgers. It also implements the ten-player purchase kernel, post-round form/morale/rating arithmetic, and a native WorkerThreadPool group API for independent round snapshots. Native round batches reject malformed input and aliased RNGs before any draw, and join before returning traces in input order. Each RNG belongs to a single match. Never call the batch API with a concurrently accessed RNG. No fast-math or floating-point contraction; Godot RNG and rating rounding remain authoritative.

The bridge still prepares match inputs, manages tactics, score rules, social incidents, event strings, per-match state publication and career/save settlement in GDScript. Full matches currently loop over native combat rounds with these GDScript callbacks; the native round-batch API is tested independently, not wired into the production LIVE path. A complete native match engine, persistent typed match state and full native match-batch API are future work. No reduction of rounds, participants, or events is permitted.

`patch_round.py` refuses a changed reference simulator, so review formula updates before re-running. Tests cover three balance versions, three overtime formats, MR15, human/NPC lobbies, pro matches, varied tactics and buys, chemistry, sabotage, complete result equality, RNG state and numerical player state. Full matches are additionally checked via worker pool, plus native round batch order/invalid-input checks. Headless measurements are not day-skip or Windows release benchmarks.

Reference tested locally: match_simulator.gd Git blob fabb78d990cc3d989a1d321ab3c0db54dd3cae5a; ranked_match_model.gd blob 69b52c4f4ab5672c6b261bbe98cd4f20dc122067. The rest of the checkout originated from Linux build 82 with selected updated dependencies; a complete current-main run is still required.
