---
name: proxy-mcp
description: >
  Connect and use Proxy's MCP server from agent clients. Use when configuring
  Proxy as a Streamable HTTP MCP server, setting bearer-token environment
  variables, checking available Proxy tools, or debugging agent access to Proxy
  Life Map, Moves, Parties, local context, and tool surfaces. Covers proactive
  notifications with proxy_notify and reminders about pending Moves.
---

# Proxy MCP

Proxy exposes a local MCP server so agents can work with the user's Life Map,
Moves, Parties, content, and connected tools.

## Setup Pattern

Use the connection details shown inside Proxy settings. Do not guess or retain
private endpoint/token values.

For agent clients that support Streamable HTTP:

1. Add a custom MCP server named `Proxy`.
2. Select Streamable HTTP transport.
3. Paste the Proxy MCP endpoint from Proxy settings.
4. Store the bearer token in an environment variable such as
   `PROXY_BEARER_TOKEN`.
5. Configure the MCP server to read that environment variable.
6. Save the server and list tools.

Treat bearer tokens, personal keys, and endpoint URLs as secrets.

## Verification

After connecting, verify the tool surface before doing work:

- `proxy_search` for hybrid BM25 + semantic + exact-ID graph search.
- `proxy_read` for progressive L0/L1/L2 node reads, batch `ids`, edges, and
  bounded k-hop causal traversal.
- `proxy_query` for compact structured node slices (`mode: "list"`), topology
  overview (`mode: "overview"`), and recent activity (`mode: "recent"`).
- `proxy_analyze` and `proxy_simulate` for leverage, goal odds, gradients, and
  counterfactual simulations.
- `proxy_mutate` for creating or updating nodes, appending entries, and
  wiring or removing edges.
- `proxy_delete` for deleting a node or an entry.
- `proxy_moves_propose`, `proxy_moves_read`, `proxy_make_move`, and
  `proxy_delete_move` for Moves.
- `proxy_notify` for short updates on the user's iPhone and Mac. Both fields
  must be nonblank (`title <= 120` characters, `body <= 500` characters).
  Optional `data` must be a JSON object (pass `{"move_id": "<id>"}` to open a
  Move on tap). Use a Move for decisions.
- `proxy_submit_feedback` for a user-approved diagnostic product report with
  the user's verbatim words, relevant logs, and a Proxy-window screenshot.

If the client can list tools but tool calls fail, check:

- Proxy is running.
- Local access is enabled in Proxy settings.
- The bearer token environment variable is present in the agent process.
- The MCP endpoint matches the active Proxy instance.
- The agent client has permission to use local/network tools.

## Operating Rules

- Explore before writing. Use read tools first when context may already exist.
- Prefer Moves for user-visible proposals instead of silently mutating state.
- Never print bearer tokens or personal keys into chat, logs, commits, or docs.
- Preserve exact tool error messages when reporting failures.
- If multiple Proxy instances are open, verify which one owns the MCP endpoint.

## Proactive Notifications

Stay silent on routine checks when nothing actionable has changed.
Match each update to the stakes for the user.

- **Low stakes.** For everyday news, small wins, or a vendor saying "You're
  in the final stage," be warm, playful, and witty. Where an image can be shown
  (such as a Move `image` block, chat attachment, or Proxy Page), a crisp
  Bleacher Report-style quote card works too: `THE PROXY COMPANY` at the
  top-left, a smaller translucent `P` cutout at the top-right.
- **High stakes.** For serious, urgent, sensitive, financial, or legal news,
  including an outage or an unhappy investor email, use somber, direct,
  plain-spoken prose. No jokes, banter, or cute formatting.

When teammates are waiting on a time-sensitive decision, the user's personal
Proxy handles reminders. On paired Macs, only the Mac assigned to run the
reminder checks may claim or send. Use the same Mac for the life of the Move.
If the assignment is unclear, stay silent.

Before each reminder, confirm the Move is still pending with `proxy_moves_read`.
Escalate once per channel across all checks. The initial Move alert does not
count. Claim the channel in the Life Map with `proxy_mutate` before sending.
Use `proxy_notify` or `fast-reach` for `<channel>` and the actual Move ID:

```json
{
  "format": "json",
  "append_entries": [{
    "entry_type": "note",
    "content": "Reminder about <move_title> via <channel>.",
    "author": "proxy",
    "about": ["<move_id>"],
    "dedupe_key": "escalation:<move_id>:<channel>"
  }]
}
```

Send only if `append_entries[0].op` is `appended`. A `deduplicated` result or
an `already exists` error means the channel was already claimed. Skip it.

If `proxy_notify` returns `success: false` or the fast-reach channel confirms
nothing was sent, release only that channel's new claim with `proxy_delete`
(`id` set to `append_entries[0].id`, `entity_type: "entry"`) so a later check
can retry. Keep the claim for queued, pending, or unconfirmed sends.

Alert only the user via `proxy_notify` (with `data: {"move_id": "<id>"}` so a
tap opens the exact Move) plus any configured direct fast-reach channel that
reaches the user without staging a second Move. Name the decision and any
known deadline. A `queued` result from `proxy_notify` means at least one
notification queue accepted the request, not confirmed delivery. Each message
to a third party requires its own approved Move.

## Related Skills

- Use `life-map` for graph modeling and Life Map edit etiquette.
- Use `proxy-moves` for proposal/review workflows.
- Use `proxy-parties` for conversations and multi-agent sessions.
- Use `proxy-feedback` to gather evidence, redact logs, and submit a useful
  product report.
