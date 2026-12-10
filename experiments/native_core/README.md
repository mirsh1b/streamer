# NEXT ROUND: native simulation kernels

The two GDExtensions use Godot 4.7.2 official x86-64 ABI, strict IEEE floating-point operations and the same Godot RandomNumberGenerator as the script engine.

- native_round.cpp: combat event simulation for round models 1–4, MR12/MR15 versions; purchases, captain selection, event recording, settlement, rating and save data remain authoritative in GDScript. No event is discarded. The original loop remains the fallback.
- native_core.cpp: exact party balancing, ranked interest, daily routine profiles, training motivation and attribute growth. The live injury/availability/commitment checks and common player/NPC training credit ledger remain in GDScript.
- The build script derives the exact ABI header from the supplied Godot binary and builds both modules. Native payloads are hashed and embedded as raw bytes in the pack. They are extracted and rechecked at runtime. Unsupported engine/platform or absent payload uses the regular game. Set NR_DISABLE_NATIVE=1 before launch to run the ordinary script path.
- Windows release publication requires actual Windows parity tests with the exact native payload and successful startup of the packed executable with native activation. The launcher retains the existing EXE/PCK/manifest contract.

Linux development (from project root):
```sh
python3 tools/build_native_payload.py --godot /path/to/godot --platform Linux
python3 tools/run_native_checks.py --godot /path/to/godot
```

Tests compare entire round events, equipment, RNG state, exact team order, daily routines including same-day mutation, attributes and credit ledgers. The native round test also asserts that no round silently fell back.
