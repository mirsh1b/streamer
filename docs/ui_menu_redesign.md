# NEXT ROUND — launch menu redesign 01–05

Scope: approved main menu, career slots, settings, character creation, and world-creation overlay. The new scene script extends the previous menu presentation and preserves the existing boot safeguards, save-slot API, callbacks, localization, settings persistence, nickname validation, role choice, portrait gallery and generation task. The slot count is read from SaveManager and the history choices from WorldTask.DAY_OPTIONS. No economy, simulation, results, save format or progression changes.

- Home: persistent navigation, career resume and real last-played information.
- Career slots: responsive cards for available, occupied and damaged saves, preserving load, portrait editing and confirmed deletion.
- Settings: native controls and soundtrack remain; consistent sections and visible volume slider. The current main branch fixes the interface scale at 75%; the stale undefined scale_option reference is removed and a single available scale is shown disabled.
- Character creation: two-column form, three-column history selector, 30 existing portraits and visible start/back actions. Smaller viewports can scroll. Existing nickname and role callbacks remain.
- World creation: real engine notifications and counters, highlighted phase, completed/pending stages, no estimated finish time. Progress logic is unchanged.

## Verification boundary (2026-12-11)

Manual graphical review in Godot 4.7.2 at 1600×900, Mesa llvmpipe, using the existing published patch build #1058 (ed6b869b09417a0ffe01ed93c8f5a1f9d247c5e3) with the exact new presentation script locally overlaid on its PCK. Main, empty slots, settings and character creation opened. Nickname input, history selection and portrait navigation were exercised without creating a career. The world overlay was rendered using an archived progress snapshot from the previous audit, not a new simulation. No automated test suites, new simulation, release build or workflow dispatch requested or run. The full current main tree, fixed 75% scale on that tree, actual generation and save/load completion remain unverified. No release claim. A new build and automated checks require owner permission.

The local preview-only input handler for the archived loading screenshot is not part of the production script or this commit.
