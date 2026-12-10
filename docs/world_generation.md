# New world generation (v2)

New slots run 14 real calendar days, using the ordinary DM and LIVE ranked clock segment and ordinary NPC daily/competition systems. The player starts on day 15 at the original morning time, with the original rating, no matches and fresh condition. No fixed per-account match quota is imposed. The initial skill/Elo seed rules have not been changed.

The main menu and synchronous slot creation share WorldGenerationTask.generate_new. Generation owns a private career; only the completed, checked state is committed to disk. Existing slots are not regenerated. Legacy wave history stays readable and remains available to old fixture/repair callers of ensure_world; normal new slots bypass it.

The v2 immutable world_prehistory maps array stores the authentic settled FACEIT scoreboards in numeric match-ID order. The regular archive serial continues after it; archived account history links resolve from either archive. Ongoing matches and queue state carry into day 15. NPC career chronicles are recorded through the normal live settlement, not a second fabricated ledger. Account transfers may change the current profile ID but the recorded match participant remains the original one.

Run tests/world_generation_14_test.gd for the full integration/serialization regression. The longer startup generation is intentionally allowed a larger CI timeout.
