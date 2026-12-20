---
name: proxy-moves
description: >
  Create, inspect, revise, and resolve Proxy Moves. Use when an agent needs to
  propose a user-reviewed action, build interactive Move blocks, add quick
  feedback prompts, answer clarifying questions, update a Move from user
  feedback, or make/reject/defer a Move through Proxy tools.
---

# Proxy Moves

A Move is an agent proposal that waits for the person's call. It packages the
evidence needed to judge a decision, plus the exact control to carry it out.

Use a Move only when you need human judgment or authority. Do not ask again for
work already authorized, and never turn a status update into a fake vote. Log
progress as an entry on the relevant Life Map subject with `proxy_mutate`
instead. Do not execute an action that requires the person's authority until
they grant it.

Use `mail_send` to prepare external email for approval. For a reply, pass the
parent message ID as `reply_to_id`. Each email gets its own card with the sender,
recipients, subject and body. Approval sends that draft; no second tool call is needed.

## Core Shape

Use `proxy_moves_propose` to create a Move or revise one awaiting a decision.

Required fields on create:

- `id`: stable unique Move slug (for example `move-book-saturday-dinner` or
  `move-send-refund-reply`).
- `title`: short plain-English headline naming the concrete decision (2 to 6
  words, never over 10).
- `lede`: one smooth plain-English sentence naming the payoff or why now.
- `about`: array of existing Life Map node IDs the Move concerns. Search first
  (`proxy_search`) and verify known IDs (`proxy_read`) before linking.
- `blocks`: typed block objects. Each block carries a `type`.

Optional fields:

- `context`: omit whenever `title`, `lede`, and `blocks` already tell the
  story. Only include `context` when 1 or 2 short plain-English sentences of
  extra background genuinely change the decision. No lists, no headings, no
  backticks, no file paths, no commit SHAs, and no raw IDs.
- `quick_actions`: short suggested feedback prompts shown beside the Move.
- `resolve_label`: primary button label in 2 to 4 plain words (for example
  `Send Reply`, `Book Table`, `Order Sign`, or `Publish Page`). Changing the
  label does not change execution behavior.
- `on_resolve`: optional callback fired when the Move is approved (set on
  create only).

Block types:

- `copyable`: `content` and optional `label`, ready to send or copy.
- `text`: `content`, one or two short plain sentences max.
- `choice`: `question` and `options`; single answer.
- `multi_choice`: `question` and `options`; multiple answers.
- `freeform`: `question` and optional `placeholder`; open-ended input.
- `diff`: `before` and `after`.
- `before_after`: text in `before`/`after`, screenshots in `before_image`/
  `after_image` (content refs from `proxy_store_content`), or both.
- `side_by_side`: `left` and `right` with optional `left_label`/`right_label`.
- `data`: `rows` and optional `headers`.
- `image`: `ref`, a content ref from `proxy_store_content`.
- `info`: a `label` kicker (for example `Why this matters`) over short
  `content`.
- `section`: `label` and `children`.
- `row` / `column`: layout blocks with `children` (optional `weight` 1 to 12,
  nested up to 4 levels). Keep interactive blocks (`choice`, `multi_choice`,
  `freeform`) at the top level, not inside a row or column.

Give interactive blocks an `id`; user answers return keyed by it.

## Plain Human Speech, Not a Software Ticket

Every Move card must read like calm, natural human speech rather than an
engineering ticket or system log.

- **Speak everyday English on the face of the card:** `title`, `lede`, optional
  `context`, `choice` option labels, and `resolve_label` buttons must all be
  short, natural plain English that a non-technical reader understands at a
  glance.
- **No developer clutter on the card:** Never put grey inline code boxes
  (backticks), em dashes (use commas, colons, parentheses, or periods instead),
  file paths, commit SHAs, branch names, database field names, or internal
  system IDs in `title`, `lede`, `context`, `choice` option labels, or
  `resolve_label`. The plural of Proxy is always Proxy (never Proxies).
- **3-second skim test:** If the person cannot grasp the call in three seconds,
  cut half the words before calling `proxy_moves_propose`.
- **Zero triple-text:** Never restate `title` in `lede`, or `lede` in
  `context`. If a visual or draft block (`copyable`, `image`, `before_after`,
  `diff`, `choice`) speaks for itself, leave `context` empty.
- **Show, do not describe:** Prefer an `image`, `copyable`, `diff`, or
  `before_after` block over explanatory paragraphs.
- **State every consequence plainly:** Keep cost, recipients, bookings, and
  irreversibility unmistakable before the person taps. Every real action a
  choice triggers belongs on its own clear line rather than tucked inside a
  long clause.
- **Ask for approval only when the action is ready:** Validation rejects a
  single-action Approve or pull request Merge card that says "hold approval",
  "hold off on approving", "do not approve", "needs rebase first", or "wait
  until checks pass". It checks `title`, `lede`, `context`, and blocks at every
  level: `label` on `text`, `info`, `section`, and
  `before_after`; `content` (or `text`) on `text` and `info`; `after` on
  `before_after`; and `message` on `warning` and `alert`. Withdraw an unready
  card with `proxy_delete_move`; propose it again once it is ready.
- **High-stakes / legal / review Moves:** For sensitive provenance, attribution,
  or risk-hedge rules, load [accuracy-guardrails.md](references/accuracy-guardrails.md).

## Degrees of Freedom & Visual Options

- **Moves Degrees-of-Freedom law:** Never ask "what should I do here?" or hand
  the person an open-ended homework prompt. Decompose every taste, creative,
  comms, or product decision into its real independent degrees of freedom:
  concrete, finished options paired with independent pickers (for layout,
  interaction, tone, or angle) so the person can pick and mix in one pass.
- **Individual full-resolution `image` blocks (never collages):** When
  presenting visual options (mockups, designs, concepts, or UI paradigms),
  always attach separate individual full-resolution `image` blocks (typically 4
  to 5, one per option). Never combine options into a single collage or 2x2
  contact sheet.

## Good vs. Bad Moves

1. **Personal Plan (Booking Dinner)**
   - **Bad:** `"Dinner Recommendation for Ava's Birthday Visit This Saturday Night"` + three paragraphs listing ratings, transit times, and `"Option A: Laser Wolf..."`
   - **Good:** `title`: `"Saturday dinner with Ava"` | `lede`: `"All three spots have 8 PM tables near her hotel."` | Blocks: choice with three concise neighborhood options and photos | `resolve_label`: `"Book Table"`

2. **Everyday Message or Email Reply**
   - **Bad:** `"Follow-up Email Draft for Gramicci Order Support Inquiry (#i148255)"` + two paragraphs summarizing order history with inline backticks and raw IDs
   - **Good:** `title`: `"Send refund follow-up to Gramicci?"` | `lede`: `"Your $304.86 return is nine days past their refund window."` | Blocks: ready-to-send email draft in `copyable` | `resolve_label`: `"Send Email"`

3. **Purchase Approval**
   - **Bad:** `"Vendor Procurement Ticket: Doorway Studio Sign Fabrication"` + spec-sheet bullet dump
   - **Good:** `title`: `"Order the studio doorway sign?"` | `lede`: `"The $120 brass layout is readable from the street and ships Friday. Final sale."` | Blocks: mockup `image` | `resolve_label`: `"Place Order"`

4. **Work Decision or Release Sign-off**
   - **Bad:** `"Approve PR #613: Fix Cockpit minSize & Tour progress bar"` + `"CI green on 8f3a19c in WindowLayout.swift"`
   - **Good:** `title`: `"Publish the cleaner window layout?"` | `lede`: `"Keeps cards from overlapping on smaller laptop screens and hides the progress bar on the final tour card."` | Blocks: `before_after` screenshots | `resolve_label`: `"Approve Update"`

## Feedback & Hold Off Loop

1. Read the existing Move by `id` with `proxy_moves_read`. Answer clarifying
   questions in context. A request for changes (`feedback`) or **Hold off**
   (`deferred`) does not run the action or its callbacks.
2. Leave a held Move **On hold**. When a revision is ready for review, keep
   the same `id`, source context, and existing answers. Revise the copy and
   any `quick_actions` with `proxy_moves_propose` (`op: "update"` is optional).
   A copy or block revision without an explicit `status` returns a `deferred` or `feedback`
   Move to `pending`.
3. Withdraw an obsolete proposal with `proxy_delete_move` rather than reopening it.

## Resolution

Use `proxy_make_move` only to record a decision the person actually gave. People
normally decide directly in the app; resolution can fire callbacks, so never use
it to test copy.

- `made_by`: resolver identifier when recording on the user's behalf.
- `status: "made"` records approval (not proof execution finished).
- `status: "rejected"` records a veto.
- For **Hold off**, pass `status: "deferred"`. The source conversation receives
  `move.deferred` without waking the proposer. Saved answers stay on the Move; no callbacks run. The tool accepts only `made`, `rejected`,
  and `deferred` as status values. `later` and `held` are legacy values the
  runtime reads as `deferred`, not valid tool inputs.
- `response`: structured user answers keyed by block id.

Never infer approval from silence. **Hold off** is not rejection. Verify downstream
execution before reporting work complete, and report pending or failed
execution separately from approval.

## Inspection

- `proxy_moves_read`: omit `id` to list Moves by `status` (`pending`, `deferred`,
  `feedback`, `made`, `rejected`, `failed`, `cancelled`) or `about_id`; pass `id` to inspect one
  Move's full blocks, response data, quick actions, and linked subjects.
- `proxy_moves_propose`: create a pending Move or revise a `pending`, `deferred`,
  or `feedback` Move by `id` for another review.
- `proxy_delete_move`: withdraw your own `pending`, `deferred`, or `feedback` Move.

## Good Move Smell

- The title names the call in 2 to 6 plain words.
- The lede states the payoff in one smooth sentence.
- Context is omitted unless it genuinely changes the call.
- Zero backticks, zero em dashes, zero file paths, and zero commit SHAs appear
  anywhere on the card face.
- Visual or draft blocks carry the weight while prose stays out of the way.
- Visual options ship as separate individual full-resolution `image` blocks,
  never as a single collage or 2x2 contact sheet.
- The primary button names the real action in plain English.

For synthetic regression checks, see [copy-regressions.json](references/copy-regressions.json)
and [reviewer-regressions.json](references/reviewer-regressions.json).
