# Stage 10 — dialogue, social events and secrets

Status: IN PROGRESS (assigned parallel work). Earlier identity stages and their verification gates are not marked complete.

## 10A — actual conversation context (first increment)

Explicit follow-ups such as "why" / "а подробнее" must refer to an actual answered private conversation, not an ignored or queued question. The previous loop selected the latest outgoing question, even with no response. The new read-only helper validates contact, matching question and response serials, delivery, topic, chronology, a seven-day window and non-action/non-recall response text. Exact duplicate rows are harmless; conflicting serials are ignored. Newly authored direct/deferred replies explicitly record whether they are eligible discussion responses. Historical rows with a complete matching pair remain compatible; old rows without explicit response linkage are not guessed. Legacy pairs without the new eligibility field cannot distinguish every historical spam-removal reply. No migration, automatic disclosure, new trust gain formula or world simulation is introduced.

Production hook: social_dialogue.gd, explicit follow-up branch; immediate and deferred reply metadata. This uses the existing account-local private thread; independent person-local LINK dialogue and NPC-to-NPC production parity still depend on stages 3–6. The helper does not know the player, resolve owners or access the roster; a caller must supply its own authorized thread.

Local validation: exact helper and tests/identity_dialogue_context_test.gd, Godot 4.7.2.stable.official.ed1daf0bf, minimal isolated project, 19/19 checks, 0.33 seconds. Cases include ignored newer question, missing/other-contact pair, future/expired answer, invalid chronology, mismatched topic, explicit spam-removal flag, recall, actions, duplicate/conflicting serial, latest delivered response, malformed rows and read-only input. This is not a full-game or save-load test. Source integration reviewed; current-main production, real career save/load and GUI behavior remain unverified. No new runner or simulation was dispatched.

## Remaining stage 10 gates

- 10A: verify exact integrated source in a current full project, immediate/delayed conversations and real saves; audit person-local thread ownership and symmetry when stage 3B lands.
- 10B: bind social events to actually settled encounters and relationship changes for all physical persons. No fabricated events or extra trust reward, no global NPC knowledge or account-to-person inference. Test delivery, repeat/reload, ignored events and access.
- 10C: secrets and voluntary disclosure. Use explicit recipient-local evidence, separate claims from confirmed evidence, preserve source event and chronology, prohibit hidden owner/contract lookup and global disclosure. Establish recipient authorization and actual delivery/read first; no public reveal until stage 5–7 permission and knowledge adapters are verified. No new balance or disclosure probabilities without agreement.
- 10D: RU/EN conversation and secret presentation, comparative game captures, NPC/human parity, recovery and performance. Do not mark the stage complete before these gates pass.
