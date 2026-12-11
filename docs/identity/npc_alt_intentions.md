# NPC alternate-account decisions (v1)

The person owns psychology, skill, recovery, social relationships and work
commitments; the selected FACEIT account owns its actual ELO and match history.
No combat formula, kill cap, rating reward or shared activity cap is changed.

* Autonomous ordinary queue selection chooses a single account per person/day.
  Both human searches and LIVE use that account. The old independent smurf
  injection in human matchmaking is removed. Explicit invitations/rematches
  use the requested account; loan/helper work continues to take priority.
* The private policy evaluates recent real primary-account losses, confidence,
  fatigue, motivation, personality, rating drawdown, role mastery and existing
  trusted rank-compatible friendships. The reason is the strongest eligible
  preference over a stable individual threshold, not a fixed daily 20% roll.
  Day variation is deterministic; it never creates an otherwise absent motive.
  An experiment changes the preferred role of the match profile, not ability.
* Historical imported aliases retain their rating and history. Their unknown
  original motive is not reconstructed. New voluntary registrations require a
  stronger personal motive, sufficient money, and all existing registration,
  special-identity and alias-count guards. At most one voluntary registration
  per world week; there is no guarantee of a registration. An existing alt
  satisfies the ordinary motives: a second voluntary account requires an actual
  incompatible friend-rank gap. Registration after
  a served anti-cheat ban has a separate willingness decision. A returning
  account is preferred only during the first 14 days after expiry, not forever.
* Ordinary queue intent is persisted in the person's private dictionary for the
  current and recent dates. The accepted match freezes that motive. Actual
  settled alt matches record the reason, owner, day and match id in a private
  account ledger (64 recent events + lifetime counts). Existing matches whose
  motive was not recorded remain UNRECORDED. Boost contracts stay independent.
* Friends can be considered through the selected account's physical owner in
  private party formation. An intention to play with a friend does not ensure a
  group; the existing compatibility and availability rules still apply. Hidden
  aliases never gain public club affiliation.
* Only successful ASK disclosure records a motive for the player's investigation
  card. Confirmed friends can ask again on a later day, including after an
  indirect identity investigation; previous disclosures remain dated snapshots.
  Statistical identity clues do not expose private future decisions.

## Validation pending

No game execution, simulation or tests performed for this change (requested
restriction). Before release, check GDScript parsing; migration from an old
save; registration accounting; repeated queue refresh and reload; aliases
across midnight; main/alt owner uniqueness; friend groups; paid work and
suspensions; private disclosure; and multi-day rate of alias creation/usage.
The new thresholds and frequency are policy choices, not calibrated results.
