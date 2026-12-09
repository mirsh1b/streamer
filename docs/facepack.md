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

Biography data is in scripts/player_bio.gd. VERIFIED contains sourced real-world text. PENDING_REAL remains incomplete; FICTION is generated offline from stable NPC ID and preferred role. Simulated career outcomes are fictional. Existing portraits are fallback artwork, not newly authored individual illustrations.

Progress: 8 sourced short biographies, 4 photo sources curated (images not bundled), procedural fictional biography fallback. Future batches should add verified bios and licensed portrait sources without altering existing IDs. 
