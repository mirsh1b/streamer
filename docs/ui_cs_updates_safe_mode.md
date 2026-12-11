# Design safe mode — service UI 22 (CS2 Updates)
2026-12-11

Approved service concepts 15, 17–23. Only CS2 Updates is integrated in this change. The service UI had no changes since 2026-12-09; its source matched the last published release. The other approved concepts remain queued, not rejected.

- AIM Hub: recent shared occupancy and native navigation changes (360f7411, 6dd0a614).
- Skin marketplace: recent trade validation work (b9a0435b).
- DARKNET: recent receipt and chat work (07787a68).
- LINK: ongoing goal/profile editor changes (4e7c226a).
- Professional clubs: team calendars and presentation (9b877040, 7889278a).
- Transfers: shared official scheduling and branded club-market cards (041a6c24, 7889278a).
- Mail: new exact visible read receipts (f4b58dd7), with subsequent work on the shared receipt pipeline.

Changes are restricted to scripts/cs_updates_ui.gd: editorial header, independent current-version card, active-tab underline, larger archive entries, selected-release article hierarchy, more readable change descriptions, responsive current-meta cards. Existing CSNotes, CSCurrentMeta, CSRelease_*, CSArchivePrev/Next, CSMetaVersion, CSReleaseDetail, CSChange_* and CSMeta_* names and callbacks are retained. The selected archive page, dates, version serials, real changes and zero-centered power-offset bars retain their original computation. No engine, save schema, browser routing, match balance, or other service files changed. The mockup's "1.0" baseline coefficient wording was not copied: actual values are zero offsets.

Manual graphical review: Godot 4.7.2, 1600×900, Mesa llvmpipe; published release ed6b869b09417a0ffe01ed93c8f5a1f9d247c5e3 (patch #1058), then the same PCK locally overlaid with the exact replacement source (blob 559844bf5899123094d50fe007f6ad6dd44fd995). Existing copied career, day 2, paused clock; patch notes and current meta tabs opened successfully and displayed the same baseline version 1.00 and offsets. No new career/world creation, automated tests, simulation workflows, or release builds launched. Full latest-main compilation, current-main 75% scale, later archive pagination and nonzero patches are not verified; no claim of release readiness. Recheck all dependencies and each deferred service's recent history before integrating its concept. Do not treat this document as an exclusive ownership lock.
