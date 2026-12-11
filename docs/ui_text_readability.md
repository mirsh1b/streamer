# Native UI readability

Shared typography now keeps authored headline sizes and uses 13 px captions,
14 px controls and descriptive labels, 15 px base text, 16 px native tooltips
(logical pixels before the user's existing UI scale). Main menu, career,
FACEIT, AIM, CYBERSHOKE, LINK, DARKNET and other native-control pages share
the same policy through InterfaceUI and the scene-local incremental text pass.

Newly attached text nodes are batched after construction; no recurring frame
scan, simulation, or timer is added. Existing explicit larger text remains
unchanged. Tooltips use the platform accent and more padding. Compact layout
rules still measure the current font. Custom-painted charts, badge art,
per-cell custom fonts, and embedded BBCode font sizes are not automatically
resized; they need individual visual inspection.

Manual verification pending: 70–120% UI scale, 720p/1080p/1440p, Russian and
English; check long labels, dense match tables, fixed-height rows and dialogs.
No tests, builds or simulation triggered for this patch.
