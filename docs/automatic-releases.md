# Automatic releases

Game: each main push builds a Windows executable; successful export and Windows startup smoke trigger Stable publication. Launcher: changes to launcher sources trigger its separate build, UI/HTTP tests, real Windows startup and self-update/rollback tests, then publication.

The release recovery workflow runs every 15 minutes (GitHub scheduling may be delayed), on manual dispatch, and when its own code changes. It detects missing builds or stale publication pointers, requests at most one retry of failed jobs per run, and does not start duplicate jobs while a channel is active. Persistent code errors require a fix on main; the watchdog never edits game code or bypasses tests. Previous published versions remain available. Queue maintenance regularly removes superseded automatic queued game exports/startup checks without cancelling active builds, launcher builds, or manual runs.

Check Actions > Automatic release recovery for decisions and errors. The launcher checks its own stable manifest and game stable manifest separately. Launcher updates do not need a rebuild for every game-only patch.
