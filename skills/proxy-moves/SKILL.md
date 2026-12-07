---
name: proxy-moves
description: >
  Create, inspect, revise, and resolve Proxy Moves. Use when an agent needs to
  propose a user-reviewed action, build interactive Move blocks, add quick
  feedback prompts, answer clarifying questions, update a Move from user
  feedback, or make/reject/defer a Move through Proxy tools.
---

# Proxy Moves

A Move is an agent proposal that waits for the user. It packages the minimum
evidence needed to judge a call, plus the exact control to fire it.

Use a Move only when you need user judgment or authority. Do not ask again for
work already authorized, and never turn a status update into a fake vote. Log
progress as an entry on the relevant Life Map subject instead. Do not execute
an action that needs the user's authority until they grant it.

## Core Shape

Create Moves with `proxy_create_move`.

Required fields:

- `id`: stable unique move id.
- `title`: short headline naming the concrete decision (2-6 words).
- `lede`: one punchy sentence naming the payoff or why now.
- `blocks`: typed block objects. Each block carries a `type`.

Optional fields:

- `context`: omit whenever `lede` + blocks already tell the story. Only use
  `context` when 1-2 short plain sentences of extra background genuinely change
  the decision. No lists, no headings, no raw IDs.
- `quick_actions`: short suggested feedback prompts shown beside the Move.
- `resolve_label`: primary button label (2-4 words, e.g. `Send Email`,
  `Book Laser Wolf`, `Approve PR #638`). Changing the label does not change
  execution behavior.
- `about`: array of Life Map node ids the Move is about. Search first
  (`proxy_search`) and verify known ids (`proxy_get`) before linking. Prefer
  `about` over the older `link_to`.

Block types:

- `text`: `content`, one or two short sentences max.
- `choice`: `question` and `options`; single answer.
- `multi_choice`: `question` and `options`; multiple answers.
- `freeform`: `question`; open-ended input.
- `diff`: `before` and `after`.
- `before_after`: text in `before`/`after`, screenshots in `before_image`/
  `after_image` (content refs from `proxy_store_content`), or both.
- `image`: `ref`, a content ref from `proxy_store_content`.
- `info`: a `label` kicker (e.g. `Why this matters`) over short `content`.
- `section`: `label` and `children`.
- `row` / `column`: layout blocks with `children` (optional `weight` 1-12,
  nested up to 4 levels). Keep interactive blocks (`choice`, `multi_choice`,
  `freeform`) at the top level, not inside a row or column.

Give interactive blocks an `id`; user answers return keyed by it.

## Visual Taste & The 3-Second Skim Test

A Move is skimmed, never studied. Write like a sharp chief of staff, not a
compliance memo.

- **3-second test:** If the user cannot grasp the call in three seconds, cut
  half the words before calling `proxy_create_move`.
- **Zero triple-text:** Never restate `title` in `lede`, or `lede` in
  `context`. If a visual block (`image`, `before_after`, `diff`, `choice`)
  speaks for itself, leave `context` empty.
- **Show, do not describe:** Prefer an `image`, `diff`, or `before_after` block
  over a paragraph. For UI work, capture the running app with `proxy screenshot`,
  store both PNGs via `proxy_store_content`, and put both refs in one
  `before_after` block.
- **One coherent call:** Ask for the exact missing judgment, not every possible
  preference. Offer real alternatives without shaming refusal.
- **Match the stakes:** Keep cost, irreversibility, and approval consequence
  obvious before the user clicks. Keep internal implementation jargon out of
  user-facing copy.
- **Never post contradictory Approval/Merge Moves:** A single-action `Approve` or
  `Merge` Move must never tell the user in `lede`, `context`, or `text`/`info`
  blocks to `"hold approval"`, `"hold off on approving"`, `"do not approve"`,
  `"needs rebase first"`, or `"wait until"` rebase or CI passes (validation
  rejects contradictory single-action Approve/Merge Moves). If an open Move
  becomes unready while rebasing or fixing CI, withdraw it via
  `proxy_delete_move` and re-propose only once ready.
- **High-stakes / legal / review Moves:** For sensitive provenance, attribution,
  or risk-hedge rules, load [accuracy-guardrails.md](references/accuracy-guardrails.md).

## Good vs. Bad Moves

1. **Personal Choice (Dinner)**
   - **Bad:** `"Dinner Recommendation for Ava's Birthday Visit This Saturday Night"` + 3 paragraphs listing Yelp ratings, transit times, and `"Option A: Laser Wolf..."`
   - **Good:** `title`: `"Saturday dinner with Ava"` | `lede`: `"All three have 8 PM tables near her hotel."` | Visual: 3 restaurant photo tiles | `context`: *(omitted)*

2. **Proactive IRL Discovery**
   - **Bad:** `"Unlisted 35mm Film Screening Event Detected in Bushwick Area Tonight"` + paragraph explaining how the agent found it, caveats about ticket availability, and `"Based on your saved preferences..."`
   - **Good:** `title`: `"35mm Akira screening, 6 blocks away"` | `lede`: `"8:30 PM at Troutman St Loft. Your evening is open."` | Visual: walking map + venue photo | Buttons: `Claim Seat` / `Pass`

3. **Outbound Email / Message Draft**
   - **Bad:** `"Follow-up Email Draft for Gramicci Order Support Inquiry (#i148255)"` + 2 paragraphs summarizing order history before showing the email
   - **Good:** `title`: `"Send Gramicci refund follow-up?"` | `lede`: `"Order #i148255 ($304.86) is 9 days past the refund window."` | Visual: clean ready-to-send email box | Buttons: `Send` / `Edit`

4. **Work / PR Approval**
   - **Bad:** `"Review and Approve Root PR #638: Windowed Cockpit Layout, OOBE Setup Polish, and Tour Refinements"` + 150-word changelog dump with commit SHAs
   - **Good:** `title`: `"Approve windowed Cockpit & tour polish (#638)?"` | `lede`: `"Fixes window min-size overlap and hides closing-card progress bars. CI green."` | Visual: before/after screenshot | Buttons: `Approve` / `Request changes`

## Feedback & Hold Off Loop

When the user asks a clarifying question, requests changes (`status: "feedback"`),
or chooses **Hold off** (`status: "deferred"`, shown as **On hold**):

1. Read the Move with `proxy_get_move` (or `proxy_moves_read`).
2. Do not execute the Move's action while `deferred` or `feedback`, and do not
   treat **Hold off** as a veto (`rejected`).
3. Preserve source context and existing user responses.
4. Once the revision or prerequisite is ready, update the existing Move in place
   with `proxy_moves_propose` / `proxy_update_move` instead of creating a
   duplicate. Revising a `deferred` or `feedback` Move automatically transitions
   its status back to `pending` for review.
5. If the Move is no longer ready or needed (for example while resolving merge
   conflicts or red CI on a PR), withdraw it with `proxy_delete_move`.
6. Refresh `quick_actions` if better follow-ups are now obvious.

## Resolution

Use `proxy_make_move` only to record a decision the user actually gave. The
user normally decides in the app; resolution can fire callbacks, so never use
it to test copy.

- `made_by`: required resolver id (normally `user`).
- `status: "made"` records approval (not proof execution finished).
- `status: "rejected"` means declined (veto).
- `status: "deferred"` puts the Move **On hold** (`move.deferred`) without
  running callbacks or permanently rejecting it (`"later"` and `"held"`
  normalize to `"deferred"`).
- `response`: structured user answers keyed by block id.

Never infer approval from silence. **Hold off** (`deferred`) is not rejection.
Verify downstream execution before reporting work complete, and report pending
or failed execution separately from approval.

## Inspection

- `proxy_list_moves`: find Moves by `status` (`pending`, `deferred`, `feedback`,
  `made`, `rejected`, `failed`), `about_type`, or `about_id`.
- `proxy_get_move`: inspect full blocks, response data, quick actions, and
  linked subjects.
- `proxy_update_move`: revise fields, blocks, quick actions, or status
  (re-opening `deferred` and `feedback` Moves to `pending`).
- `proxy_delete_move`: withdraw an unready or obsolete Move (`pending`,
  `deferred`, or `feedback`).

## Good Move Smell

- The title names the call in 2-6 words.
- The lede states the payoff in one breath.
- Context is omitted unless it genuinely changes the call.
- Visual blocks carry the weight; prose stays out of the way.
- The primary button matches the real consequence.

For synthetic regression checks, see [copy-regressions.json](references/copy-regressions.json)
and [reviewer-regressions.json](references/reviewer-regressions.json).
