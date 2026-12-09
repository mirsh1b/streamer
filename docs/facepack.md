# NEXT ROUND facepack
Optional portraits are read from `user://facepack/npc_ID.webp`, or bundled `res://assets/facepack/npc_ID.webp` when present. User files take priority. No online requests occur in the game. Restart after changing the pack. Existing SVG art remains the fallback; alternate accounts do not resolve to their owner's portrait.

Windows: `%APPDATA%/Godot/app_userdata/NEXT ROUND/facepack`.
Linux: `~/.local/share/godot/app_userdata/NEXT ROUND/facepack` (unless XDG_DATA_HOME overrides it).

Install Python Pillow, then run from the project root:
```
python -m pip install Pillow
python tools/build_facepack.py --output "PATH_TO_FACEPACK"
```
The downloader uses only the explicit Commons file manifest, stores per-photo attribution beside the portrait, and reports failures. Some available photos are archival, not current roster photos. Do not remove attribution or substitute random people for fictional players.

Biography data is in scripts/player_bio.gd and scripts/player_lore_catalog.gd. VERIFIED contains individually sourced real-world text. REFERENCE combines public reference data (from data/real_player_birthdays_sources.json and the existing streamer catalogue) with explicitly labelled simulation roles; it does not invent real-life events. FICTION uses stable ID-specific story combinations, plus four custom biographies. Real-world source dates are not treated as current Elo or team membership. All 1030 original players have bilingual text; future generations also receive a stable fictional biography. Alternate accounts remain private. Optional portrait downloads are manual-only during the lore pass.

Lore coverage: 136 individually sourced biographies, 260 reference-based profiles, 634 fictional biographies (4 custom, 630 distinct generated combinations). Latest pass added 36 factual profiles covering B8, Legacy, 3DMAX, SAW, international roster transfers and former professionals who also stream. All source links refer to historical career facts, not simulated results. Photos and artwork were unchanged in this pass.

## Bundled 2D portrait pack

52 original AI illustrations are now included in `assets/facepack/` (256×256 WebP): 36 fictional NPCs and 16 priority pros/streamers. Public-figure portraits are artistic interpretations, not verified photo likenesses. See `assets/facepack/manifest.json` for the stable ID mapping. Existing user-supplied photo packs retain priority; the game needs no network to display the bundled artwork. Other NPCs retain their original fallback art.
