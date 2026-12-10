# Known issues / gates

- Current LINK private dialogs use current FACEIT state; planned stage 3.
- Current account investigation uses hidden OVR/true owner information; planned stages 5–7.
- Current storage uses legacy person IDs and account slot IDs in several graphs; planned stable UID migration.
- Stage 1A snapshot is internal, derived, not a fully validated registry or a replacement for save normalization. Incomplete/malformed input and legacy active-loan repairs need real integration tests. No active consumers until stage 1B/1C passes.
- Full local checkout and PCK startup blocked by GitHub DNS failure. CI and full-game validation not yet confirmed.
- Main is actively changing from parallel work; use current head and non-forced updates.
