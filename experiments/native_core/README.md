# Experimental exact C++ kernels (Godot 4.7.2)

Opt-in research only. No library is bundled with the stable build and this directory is ignored by Godot. The normal game uses the allocation-free GDScript team solver. If a separately built and verified library registers NRNativeCoreV1, that solver can use operation 0 with validated slots and the ranked intent gate can use operation 1.

Operations of NRNativeCoreV1.compute(int, PackedFloat64Array):

- 0: ten Elo values followed by ten fixed-party flags; returns five original indices per team, exact original tie order.
- 1: [day, minute] followed by [Godot String.hash(), category code, marathon flag, CHASE flag]. Returns ranked intent only, not availability. Category codes follow the order in native_core.cpp. An optional main-thread branch in wants_ranked uses this formula only if the experimental class is registered. All live availability checks and queue mutations remain in GDScript. Unknown categories, rejected input and worker threads use the original path. No speculative snapshot across a yield.
- 2: [day] followed by [Godot String.hash(), active plan flag]. Returns motivation, not training progress. Existing cached GDScript remains in use.
- 3: 29 Float64 values per participant, representing the exact cached round-power formula and dynamic inputs; not the complete combat engine. Current gameplay rounds remain GDScript.
- Invalid input returns an empty array. No persistent state, RNG draws, career mutations or simulation shortcuts.

To reproduce the isolated Linux tests, run:
    
    python3 experiments/native_core/run.py --godot /path/to/Godot_v4.7.2-stable_linux.x86_64

Requires g++ (C++17). The tested engine is 4.7.2.stable.official.ed1daf0bf. The runner obtains its GDExtension header directly from Godot, builds with strict floating-point options, and validates all four kernels using independent GDScript oracles. Timing includes packing of prepared numeric inputs, not necessarily every live-state extraction cost. Training comparison is against the uncached formula. Windows ABI, acceleration of the current full MR15 build and full MR15 native combat are not established; do not enable this experiment in release builds yet.

For an isolated Linux integration checkout, add --output /path/to/new/output-directory to export the verified library and descriptor. Copy both files into the root of that disposable checkout, import the project again, then run tests/npc_party_balance_exact_test.gd and tests/native_ranked_exact_test.gd. Remove both files and re-import to return to the ordinary path. The dedicated native-core-validation workflow does this without touching any release artifact or user save.
