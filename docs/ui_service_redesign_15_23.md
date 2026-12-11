# Service interface redesign — approved concepts 15, 17–21, 23

2026-12-11. The owner explicitly allowed integration while other developers continue their work. Preserve all concurrent gameplay changes. Concept 22 (CS2 Updates) was integrated separately.

## Scope
- AIM Hub: duel heading, wrapping metric and discipline cards, real workspace width, more visible existing matchmaking actions.
- Skin market: editorial masthead, tab indicator, catalogue and inspector typography, real price labels. Existing inventory, listing, offer, case, filter and trade callbacks retained.
- DARKNET: pink editorial navigation and headings; empty filtered market includes working shortcuts to existing deal and rules sections. Existing prices, contracts, account access, messages and receipt code untouched.
- LINK: private-message heading, selected contact styling, conversation bubble accents; at a wide viewport a third contact pane holds the existing verified-contact summary and authorized disclosure panel. No new identity lookups or data grants. Existing read-visibility observer and message callbacks retained.
- Professional clubs: team-specific artwork, expanded headings, visible tab indicator; career contract navigation styled without changing group selection. New team schedule tab retained.
- Transfers: club market header, hierarchy, finance and ledger captions; current values and all callbacks unchanged.
- Mail: explicit message selection retained; on wide workspaces the existing folder list and selected letter share a reading layout. Empty reader does not open or acknowledge mail automatically. Existing reward/read/archive/action logic preserved; narrow view keeps dedicated letter page.

## Review boundary
Changes are presentation-only modifications against the current main files, not a reconstruction from the older screenshots. Original blob identities were checked immediately before a non-forced main update; unrelated intervening commits were preserved. Static review of affected source sections only. No automatic tests, simulation, new career, workflow dispatch, export, or graphical run of this patch was performed in this turn. No claim of release readiness, pixel-perfect match or absence of runtime defects. Manual before/after screenshots on the exact new revision and verification at the current UI scale, narrow viewport, long lists, selected and empty states, real chat reading and mail interactions remain pending. A release must be separately authorized; do not present old mockups as screenshots of this implementation.
