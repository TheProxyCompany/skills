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

Create or revise pending Moves with `proxy_moves_propose`.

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
- `ranking`: `question` and `options`; drag-to-order ranked choice voting.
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
  `ranking`, `freeform`) at the top level, not inside a row or column.

Give interactive blocks an `id`; user answers return keyed by it.

## Choice Options Are Always Editable

Every `choice` and `multi_choice` block lets the person reword any option or
add a custom option, on desktop and ProxyMobile, including when the Move has
`on_resolve` or the block has `on_response`. Never assume the answer matches
one of the listed options.

The answer JSON carries the text the person chose under the block id. A
reworded option also carries `<id>.edited_from` with the option it started
from (for `multi_choice`, a map of original wording to edited wording), so a
callback that needs the original option can read it there. Callbacks must
read the answer as typed from the response JSON (or from `{value}` for a
block callback) and handle custom wording.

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
- **High-stakes / legal / review Moves:** For sensitive provenance, attribution,
  or risk-hedge rules, load [accuracy-guardrails.md](references/accuracy-guardrails.md).

## Steering by Degrees of Freedom (Co-Creation Moves)

Moves are for steering, not rubber-stamping. Never ask "what should I do here?"
or hand the person an open-ended homework prompt. Any time an agent is about to
make an implicit taste, creative, copy, framing, or scope decision on the
person's behalf, decompose it into its real independent **degrees of freedom**
on the Move so the person can pick and mix in one pass:

1. **Lead with concrete alternate futures (individual full-resolution `image`
   blocks, never collages):** Show 3 to 5 genuinely different directions up top
   (separate full-resolution `image` blocks, one per option, or contrasting
   drafts) so the person reacts to real contrast instead of a blank page. Never
   combine options into a single collage or 2x2 contact sheet. For UI mockup
   Moves, always start from a real before-screenshot of the app edited in place
   (never generated from scratch) with minimal text so every detail is legible
   at native scale.
2. **Factorize into 3 to 4 orthogonal axes:** Stack 3 to 4 top-level `choice`
   or `multi_choice` blocks, one per independent degree of freedom (for example:
   visual direction, centerpiece or layout, exact verbatim headline, exact
   verbatim message or destination). Pre-select your best recommendation on each
   axis so one tap still ships if you nailed it, and write every copy option as
   the exact words that will ship.
3. **Use `ranking` for multi-human preferences:** When several proxies poll
   their humans on shared options, use a `ranking` block so the team can submit
   ranked-choice preferences cleanly.
4. **Keep it one stage unless Stage 1 unlocks Stage 2:** Default to one crisp
   mixing-board Move. Only split into two stages (such as a fast mood board
   first, then the finished artifact Move) when the first choice genuinely
   changes what the second stage can build.
5. **End with one optional `freeform` tweaks box:** Give the person one clean
   slot to combine pieces or add a final note.

Keep every question, section label, and option in plain everyday English (no
raw markdown clutter, no backticks, no em dashes, no internal jargon). See the
canonical exemplar in [gold-standard-cocreation-move.md](references/gold-standard-cocreation-move.md).

## Stage a Ready Move Instead of Chat Question Lists

When the person asks to book, change, or reschedule something, pull live options
and stage a ready Move with concrete pickers and execution instead of ending the
chat reply with numbered questions.

## Cap Every Card at 3 to 4 Decisions

Count the decision blocks (`choice`, `multi_choice`, `freeform`, `numeric`,
`toggle`, `ranking`, `date`, `file_upload`, `color`, `secret`, `rating`,
`native_view`) anywhere on one card, wrapped layout rows included. A card
carries at most 4, and the engine refuses to stage or update a card that asks
for more, so the split happens before the person ever sees it.

When a change surfaces more than 4 decisions, do not trim the questions and do
not drop them into prose. Split them into a chained Move Journey grouped by
theme, with at most 3 decisions per step: propose Step 1 now, queue the rest,
and open each later step as the person locks the one before it. Order stays
choices first, then film, then proof.

## Name Provenance and Show Every Axis

An email or text Move names the recipient, the reason, what authorized it, and
the machine and habit staging it. A financial or reply Move shows every unread
message in the thread first, and each unchosen scope, price, or cadence becomes
its own option rather than a default decided in prose.

## Tufte Discipline for Move Visuals and Tables

When a Move attaches charts, screenshots, `before_after` frames, or `data`
tables, apply Tufte quantitative design discipline so the person can judge the
evidence at a glance:

- **Aligned before/after frames:** Keep `before_image` and `after_image` in the
  same visual frame (identical crop bounds, zoom scale, and axes). Never crop
  or rescale one side to exaggerate a difference.
- **Direct labels, honest scales, zero chartjunk:** Strip heavy borders,
  redundant gridlines, 3D effects, shadows, and floating legend boxes from
  charts attached to `image` blocks. Label lines and bars directly on the data,
  pair every metric with a baseline or delta, and reserve strong color strictly
  for the focal change or warning. Never generate quantitative charts with a
  diffusion image model; render them from code (HTML/SVG or matplotlib).
- **Scannable `data` tables:** Sort rows by analytical meaning (largest impact,
  cost, or delta first) rather than alphabet unless lookup is the task. Keep
  units and precision consistent down every column, include deltas or baselines
  so the person never has to mentally subtract, and use prose instead of a
  table or chart when the whole point is one sentence.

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

## Feedback Loop

When the person asks a clarifying question or requests changes:

1. Read the Move with `proxy_moves_read` (`id`).
2. Preserve source context, status, and existing user responses.
3. Update the existing pending Move in place with `proxy_moves_propose`
   (`op: "update"` or passing the existing `id`) instead of creating a
   duplicate. Make the revised Move shorter and clearer than before.
4. Refresh `quick_actions` if better follow-ups are now obvious.

## Resolution

Use `proxy_make_move` only to record a decision the person actually gave. People
normally decide directly in the app; resolution can fire callbacks, so never use
it to test copy.

- `made_by`: resolver identifier when recording on the user's behalf.
- `status: "made"` records approval (not proof execution finished).
- `status: "rejected"` means declined.
- `response`: structured user answers keyed by block id.

Never infer approval from silence. "Later" is not rejection. Verify downstream
execution before reporting work complete, and report pending or failed
execution separately from approval.

## Inspection

- `proxy_moves_read`: omit `id` to list Moves by `status` (`pending`, `made`,
  `rejected`, `deferred`, `cancelled`) or `about_id`; pass `id` to inspect one
  Move's full blocks, response data, quick actions, and linked subjects.
- `proxy_moves_propose`: create a new pending Move or revise an existing
  pending Move by `id`.
- `proxy_delete_move`: withdraw or remove a Move that should no longer stand.

## Good Move Smell

- The title names the call in 2 to 6 plain words.
- The lede states the payoff in one smooth sentence.
- Context is omitted unless it genuinely changes the call.
- Zero backticks, zero em dashes, zero file paths, and zero commit SHAs appear
  anywhere on the card face.
- Visual or draft blocks carry the weight while prose stays out of the way.
- Visual options ship as separate individual full-resolution `image` blocks,
  never as a single collage or 2x2 contact sheet.
- Charts, `before_after` frames, and `data` tables use aligned scales, direct
  labels, analytical sorting, and zero chartjunk.
- The primary button names the real action in plain English.

For synthetic regression checks, see [copy-regressions.json](references/copy-regressions.json)
and [reviewer-regressions.json](references/reviewer-regressions.json).
