---
name: proxy-cli
description: >
  Control a running Proxy instance via the proxy CLI. Use when: running or creating
  party sessions, sending messages to agents, starting standing parties, managing
  agents/loadouts/models, checking system health, configuring harnesses/integrations,
  inspecting Work and workspaces, generating or editing images, generating video,
  or any programmatic interaction with Proxy.
  Triggers: "create a party", "send to proxy", "proxy session", "talk to agents",
  "start a party about X", "start the party", "proxy model", "proxy harness",
  "proxy config", "proxy work", "proxy image", "proxy video", "generate an image",
  "generate a video".
  Requires Proxy to be running (port 51711 default, or $PROXY_PORT).
---

# Proxy CLI

Binary: `proxy`. `~/.local/bin/proxy` links to the copy inside the installed app bundle (`Proxy.app/Contents/MacOS/proxy-cli`); a worktree build carries its own copy in its bundle. Build only through `Proxy/scripts/dev_cycle.sh`.
Requires: Proxy running on localhost:51711 (or `$PROXY_PORT`).

`proxy --help` and `proxy <group> [<command>] -h` are the source of truth. Below the top level use `-h`: a nested `--help` falls through to the agent shortcut (last section) and errors. This reference was checked command by command against the installed binary (2026.11.34) on 2026-11-13; when a command is missing here, `-h` wins.

## Global Flags

- `--port <PORT>`: HTTP port (default 51711, reads `$PROXY_PORT`). Long-only: `-p` is `party start --prompt`.
- `-f, --format json|human`: output format (default json)
- `--host <HOST>`: target host (default 127.0.0.1)

Use `-f human` for readable output. Use default json when parsing responses programmatically.

## Core Workflow: Run a Party

Reuse existing roster agents. A requested model or role is not a new agent:
Fable means Claude with a Fable model and the `claude-code` harness; Gemini
Argon means Gemini with an Argon model; Astra means Codex with an Astra model
and the `codex` harness. Honor an explicitly requested compatible harness;
otherwise retain Gemini's configured compatible harness. Discover actual IDs
with `proxy agent list`, `proxy model list`, and `proxy harness list` rather
than inventing them. If an alias is ambiguous or unavailable, report that;
creating a new agent does not make a model available.

Do not use `proxy agent create` for a party's model, role, tools, or skills.
Create a roster identity only when the user explicitly wants a new reusable
agent. Names such as “Fable Coder” or “Astra Coder” belong on a seat loadout's
`display_name`, not in the agent roster. Multiple seats can use the same agent
with different loadouts.

The fast path seats roster agents by name, posts the prompt, streams the feed to stderr, and prints the transcript when the party goes quiet:

```bash
proxy party run --agents "claude,codex" --name "Pricing review" "Analyze this pricing model: ..."
proxy party run --agents "claude,codex,gemini" --flow 'author -> [reviewer*2] ~> synthesizer' "..."
proxy party run --format-id debate --agents "claude,gemini" --timeout 600 --json "..."
```

`--format-id` takes `forum`, `swarm`, `pair_programming`, or a standing party definition id (default: forum for several agents, swarm for one).

Use that fast path only when the agents' default loadouts already match the
request. For a particular model, harness, tools, or skills, use an explicit
seat loadout as below; `--agents` selects identities, not model aliases.

Or build the session by hand:

```bash
# 1. Create a session. --team accepts only `roster`; stored teams became party definitions.
proxy party session create --title "Business Model Discussion" --team roster

# 2. Or create it empty and seat participants yourself
proxy party session create --title "Quick Chat"
proxy party session add-participant <SESSION_ID> '{"agent_id":"<AGENT_ID>","role":"participant"}'

# 3. Send a message (triggers a full agent round)
proxy party session send <SESSION_ID> --content "Analyze this pricing model: ..."

# 4. Read the responses
proxy party session messages <SESSION_ID> -f human

# 5. Continue the conversation
proxy party session send <SESSION_ID> --content "What about per-model margin tiers?"
```

### Configure a seat without growing the roster

1. Inspect `proxy agent list`, `proxy loadout list`, `proxy model list`, and
   `proxy harness list`. Match the requested model by catalog name/family/variant
   and use its exact ID and provider. Check the chosen harness is available.
2. Reuse a loadout only if its model, harness, skills, and integrations already
   match. Otherwise create a named loadout on the existing agent. Do not edit
   or activate its global default just to configure this party.
3. Equip the requested skills and connected integrations on that loadout,
   then seat the existing `agent_id` with the explicit `loadout_id`.

For example, after confirming these model/harness IDs in the local catalogs
and substituting the IDs returned by the commands:

```bash
proxy loadout create '{"agent_id":"<EXISTING_CLAUDE_ID>","name":"Pricing review - Fable","display_name":"Fable","provider_id":"anthropic","model_id":"claude-fable-5-1","backend_model":null,"harness_id":"claude-code"}'
proxy loadout skill equip <LOADOUT_ID> <SKILL_ID>
proxy loadout integration equip <LOADOUT_ID> <CONNECTED_INTEGRATION_ID>
proxy party session add-participant <SESSION_ID> '{"agent_id":"<EXISTING_CLAUDE_ID>","loadout_id":"<LOADOUT_ID>","role":"participant"}'
proxy party session participants <SESSION_ID>
proxy agent self --session <SESSION_ID> --agent <EXISTING_CLAUDE_ID>
```

Equip only what the task needs; a new loadout receives default equipment, not
a copy of all equipment from the agent's existing loadout. Keep `backend_model`
null when using a catalog `model_id` so a stale custom model does not override
it. For multiple seats of the same agent, inspect each participant's
`loadout_id` and its entry in `proxy loadout list`; `agent self` selects one
seat. Inspect each loadout's equipment with `proxy loadout skill list <ID>`
and `proxy loadout integration list <ID>`; `loadout list` does not include
equipment. Verify model, harness, skills, and integrations before sending work.
Also inspect the participant's `config_overrides.seat_model`: a prior seat
override takes precedence over the loadout's model. Clear a stale override
when configuring the model through the loadout, preserving unrelated config
keys (`set-config` with a participant ID replaces that seat's config object).
For standing parties, put this configuration in `loadouts/*.md` and bind it
from `team.<role>.loadout`; omit or clear a conflicting `roles.<role>.model`
(see `party-maker`).

When changing an already seated participant, verify its current `loadout_id`
after editing the definition. `set-config` changes overrides, not the loadout
binding, and `add-participant` creates another seat. The CLI has no in-place
loadout rebind command; use the party seat's loadout selector in the app to
preserve its identity. Manifest-owned seats can reconcile on a later wake,
but manually added seats are protected. Do not send work through the old
binding or add a duplicate to work around this.

If creating/tuning/equipping fails, stop before seating or sending work.
Inspect the returned loadout ID (or `proxy loadout list`) before retrying:
creation and tuning are separate requests, so a failed tuning step can leave
a partially configured loadout. Repair that party-owned loadout rather than
creating another identity or blindly repeating creation.

### Session config (working directory)

```bash
proxy party session set-config <SESSION_ID> '{"working_directory":"/path/to/repo"}'

# Per-participant config
proxy party session set-config <SESSION_ID> <PARTICIPANT_ID> '{"working_directory":"/other/path"}'
```

### Format override (change conversation style per-message)

```bash
proxy party format list -f human
proxy party format roles <FORMAT_ID>
proxy party session send <SESSION_ID> --content "Debate this" --format-id debate
```

## Standing Parties

A standing party is a folder under `$PROXY_DATA_ROOT/parties/<id>/` (`party.yaml`, `playbook.md`, `roles/*.md`, `loadouts/*.md`); the `proxy-parties` skill covers the folder format.

```bash
proxy party definition list -f human      # id, name, device, cron, enabled, next fire, last fire
proxy party definition get <ID>
proxy party definition enable <ID>        # sets schedule.enabled in party.yaml
proxy party definition disable <ID>
proxy party definition start <ID> [-m TEXT|@FILE|-] [-t TITLE] [-d DEVICE] [--timeout SECS] [--json]  # start now (quietly without -m, or dispatch message)
proxy party start <ID> [-m TEXT|@FILE|-] [-t TITLE] [-d DEVICE] [--timeout SECS] [--json]             # same thing
proxy party definition rollover <ID>      # close the current season, open the next
proxy party definition continuation <ID>  # a definition's durable continuation state
proxy party definition resume <ID>        # resume a paused or finished continuation loop
proxy party share <ID> [--public | --private]   # print whether a party is public, or change it; a public party has a link on your proxy.ing address
proxy add <LINK> [--device MACHINE] [--enable]  # add a party, agent or habit from someone's share link (https://<name>.proxy.ing/p/<id>/); it arrives switched off without --enable
proxy party devices                       # mesh devices a manifest `device:` can name
proxy party save <SESSION_ID>             # write a live session as a standing party folder
proxy party bench [--definition ID | --conversation ID | --agents NAMES "prompt"] [--prompt-file PATH] [--flow DSL] [--rounds N] [--timeout SECS] [--include-transcript] [--json]
```

`-t/--title` names the started session (for example `PR Review #444`). `-m/--message` (alias `-p/--prompt`) is the opening message this run carries out (literal text, `@path` to read a file, or `-` for stdin); omit it to start the session quietly without sending an opening message. `-d/--device` runs this one session on another mesh device (label, device id, or unique hex prefix) and overrides the manifest's `device:` pin. `--timeout` exits 124 if the party is not quiescent in time.

## Commands Reference

### Party (sessions, messages, search)

```bash
proxy party session list [--limit N] [--include-archived]
proxy party session create [--title TEXT] [--team roster] [--message TEXT] [--json '{}']
proxy party session get <ID>
proxy party session update <ID> '{"title":"New Title","pinned":true}'
proxy party session delete <ID>
proxy party session participants <ID>
proxy party session add-participant <ID> '{"agent_id":"...","role":"participant"}'
proxy party session add-external <ID> --thread <THREAD_ID> [--role ROLE] [--name NAME] [--agent-id A] [--loadout-id L]
proxy party session add-address <ID> --username <USERNAME> [--agent AGENT] [--role ROLE] [--name NAME]   # seat another person's Proxy by proxy.ing address (their agent defaults to proxy)
proxy party session address-participants <ID>     # address participants, and whether each let the party in
proxy party session remove-participant <SESSION_ID> <PARTICIPANT_ID>
proxy party session set-config <ID> [PARTICIPANT_ID] '{"working_directory":"..."}'
proxy party session messages <ID> [--limit N] [--all] [--threads]
proxy party session send <ID> --content "message" [--format-id FORMAT]
proxy party session pause <ID>
proxy party session stop <ID>
proxy party session continuation <ID>             # durable continuation state, without firing
proxy party session adopt <ID> --anchor <GOAL_NODE_ID> --from <ROLE> [--verdict-participant ID] [--deadline RFC3339] [--max-runs N] [--min-gap-minutes N]   # make a session a durable continuation loop
proxy party search --query "text" [--limit N]
proxy party format list
proxy party format roles <FORMAT_ID>
proxy party external list [--provider codex|claude-code|hermes] [--limit N] [--include-archived] [--no-refresh]
```

### Agents

`create` creates a persistent roster identity. Party setup normally uses an
existing identity and a seat-specific loadout instead (workflow above).

```bash
proxy agent list
proxy agent get <ID>
proxy agent self --session <CONVERSATION_ID> --agent <AGENT_ID>   # your seat: participant, loadout, tools, skills
proxy agent create '{"name":"Scout","accent_color":"#4CBCF2"}'   # backend/model fields belong on the loadout
proxy agent update <ID> '{"name":"..."}'
proxy agent delete <ID>
proxy agent sync          # sync from the remote registry
proxy agent reset         # force-reset to registry defaults
proxy agent defaults list [--scope party]
proxy agent defaults set '{"scope":"party","role":"moderator","agent_id":"...","position":0}'
proxy agent defaults remove '{"scope":"party","role":"moderator","agent_id":"..."}'
proxy agent share <ID> [--public | --private]      # print whether an agent is public, or change it
proxy agent habit list <AGENT_ID>         # agents/<ID>/habits/<HABIT_ID>.json recurring habits
proxy agent habit set <AGENT_ID> '{"id":"morning","name":"Morning check","cron":"0 9 * * 1-5","prompt":"Review open work.","device":"always-on"}'
proxy agent habit remove <AGENT_ID> <HABIT_ID>
proxy agent habit share <AGENT_ID> <HABIT_ID> [--public | --private]
```

### Models

```bash
proxy model list [--provider X] [--family X] [--embedding]
proxy model get <ID>
proxy model resolve <IDENTIFIER>
proxy model family list [--party-only]
proxy model family set-variant <FAMILY_ID> <VARIANT_ID>
proxy model family set-slot <FAMILY_ID> [SLOT]
proxy model provider list [--category X]
proxy model provider get <ID>
proxy model provider access-modes <PROVIDER_ID>
proxy model provider set-access-mode <PROVIDER_ID> <MODE_ID>
proxy model target list / create '{...}' / update / delete
```

### Providers (API keys)

```bash
proxy provider list
proxy provider key set <PROVIDER> <KEY>
proxy provider key remove / status / test <PROVIDER>
```

### Harnesses (CLI agent runtimes)

```bash
proxy harness list
proxy harness status <ID>                 # claude-code, codex, opencode, openclaw, gemini-cli, hermes-agent, pi
proxy harness configure / unconfigure <ID>
proxy harness probe <ID>                  # ACP initialize/session handshake
proxy harness connect / disconnect <ID>
proxy harness set-path <ID> <PATH>
proxy harness run <ID> -- <ARGS>
proxy harness discover <ID>
proxy harness config <ID>
proxy harness config-set <ID> <KEY> <VALUE>
proxy harness schema <ID>
proxy harness tunnel get / set '{...}' / clear
```

### Integrations (MCP servers)

```bash
proxy integration list [--connected]
proxy integration get / remove <ID>
proxy integration add '{"name":"GitHub","slug":"github","transport":"http","transport_config":{"url":"..."}}'
proxy integration connect stdio <ID> '{"command":"...","args":["--stdio"],"env":{}}'
proxy integration connect http <ID> '{"url":"...","headers":{}}'
proxy integration disconnect <ID>
proxy integration tools <ID>
proxy integration import          # import from external MCP config files
proxy integration registry search [--query Q] [--category C] [--sort S] [--limit N] [--offset N]
proxy integration registry refresh
proxy integration registry install <NAME> [--curated]
proxy integration key set <SLUG> <KEY_NAME> <KEY>
proxy integration key delete <SLUG>
```

### Loadouts & Skills

```bash
proxy loadout list
proxy loadout create '{"agent_id":"...","name":"Deep Work","provider_id":"anthropic","model_id":"..."}'
proxy loadout delete / activate <ID>
proxy loadout tuning <ID> '{"provider_id":"...","backend_model":"...","model_id":"...","display_name":"...","temperature":0.7}'
proxy loadout skill list <LOADOUT_ID>
proxy loadout skill equip / unequip <LOADOUT_ID> <SKILL_ID>
proxy loadout integration list <LOADOUT_ID>
proxy loadout integration equip / unequip <LOADOUT_ID> <INTEGRATION_ID>
proxy skill source list
proxy skill source add <ID> <NAME> <PATH>
proxy skill source add-git <ID> <NAME> <REPOSITORY_URL> [--skills-path skills]
proxy skill source add-remote <ID> <NAME> <REMOTE_HOST> <REMOTE_PATH>
proxy skill source sync <ID>
proxy skill source remove <ID>
proxy skill defaults
```

### Work (workspaces)

```bash
proxy work                        # the Work feed (same as `proxy work ls [--hours N]`)
proxy work sites [--state STATE] [--root PATH] [--conversation ID]   # list workspaces; `held` is an alias for the dirty_hold state
proxy work site show <ID>         # one workspace with a live health probe
proxy work site new [--root PATH | --root-id ID] [--kind git|folder|blank] [--data-root none|fresh|imported] [--wait]
proxy work site lease <ID> [--conversation ID --participant ID | --move ID | --manual] [--goal NODE] [--lifetime firing|work] [--escape sandbox|push-branch|push|apply]
proxy work site apply <ID> [--path P]... [--force]
proxy work site merge <ID>        # commit, rebase and push the submodule work, then bump pointers
proxy work site discard <ID> [--force]
proxy work site unstick <ID>      # abort a frozen rebase/merge and clear stale index locks
proxy work site path <ID>         # cd "$(proxy work site path <ID>)"
proxy work draft <ID>             # what a workspace proposes: its draft against where it started
proxy work root list / add <LABEL> [--path P] [--kind K] / rm
proxy work pool [--root PATH]     # pool status
proxy work pool set [--root PATH] [--target N] [--max N] [--enabled true|false] [--min-free-gb N]
proxy work pool warm [--root PATH]   # start one background provision without waiting
proxy work env                    # the checkout you stand in: slot, port, data root, isolation, branch
proxy work doctor                 # per-workspace health: dirty, unpushed, stuck, held, stranded, lost
proxy work reconcile              # reconcile workspace rows against git and disk
```

Whether `proxy work site merge` may push depends on the holder's escape right: `sandbox` keeps the work in the workspace, `push-branch` parks it on `work/<ID>`, `push` lets it reach main. A standing party grants the right per seat with `worksite.escape` in `party.yaml` (spelled `sandbox`, `push_branch`, `push` there).

### Life Map

Read-only queries over the Life Map. The MCP tools (`proxy_search`, `proxy_query`, `proxy_read`, `proxy_analyze`, `proxy_mutate`, ...) cover the same ground and also write; these are for a shell.

```bash
proxy map overview [--scope SCOPE] [--limit N] [--descriptions]   # recent activity ranked by structural weight
proxy map recent [--scope SCOPE] [--limit N]
proxy map search "<query>" [--limit N]                            # text and semantic search over nodes and entries
proxy map get <ID>                                                # one node and its edges
proxy map leverage [--scope SCOPE] [--leaf-only] [--limit N]      # actions ranked by leverage
proxy map blockers <ID> [--scope SCOPE]                           # unmet NEEDS chains blocking a node
proxy map odds <ID>                                               # probability quote and weakest links
proxy map what-if <ID> [--limit N] [--scope SCOPE]                # simulate completing a node
proxy map gradient <ID> [--top-k N] [--scope SCOPE]
proxy map score-mutations <GOAL_ID> --mutations <JSON> [--goal-type T] [--scope SCOPE]
proxy map snapshot                                                # the whole graph: nodes, edges, clouds, pagerank
```

### Config & System

```bash
proxy config list
proxy config get <KEY> / set <KEY> <VALUE>       # value parsed as JSON when valid
proxy config gc get / update '{...}'
proxy system health
proxy system snapshot create / list / restore <PATH> / merge <PATH> [--include-party]
proxy system orchard status / start / stop
proxy system navigate widget <home|timeline|roster|actions|command|lifeMap|omni> \
  [--tab parties|agents|tools|skills|prompts|harnesses] \
  [--node-id ID] [--node-kind KIND] [--node-name NAME] \
  [--section network|connection|security]
proxy system navigate party [--session-id ID]
proxy system navigate attic [--section general|keys|integrations|accounts|party|orchard|proxyIng|harness]
proxy system update check / status / install     # Sparkle updates
proxy screenshot [--output path.png]
```

### Images and video

Both run on provider API keys stored with `proxy provider key set <PROVIDER> <KEY>`; `proxy image catalog` and `proxy video catalog` list the providers, their models and defaults, and which have a key.

```bash
proxy image catalog
proxy image generate "<prompt>" [--provider openai|google|fireworks|fal] [--model ID] [--size S] \
  [--quality auto|low|medium|high|xhigh|max] [--background transparent|opaque|auto] \
  [--output-format png|jpeg|webp] [-n N] [-o PATH] [--input '{"seed":7}']
proxy image edit "<prompt>" --image PATH [--provider ID] [--model ID] [--size S] \
  [--output-format png|jpeg|webp] [-n N] [-o PATH] [--input JSON]

proxy video catalog
proxy video generate "<prompt>" [--provider ID] [--model ID] [--image PATH|URL] [--last-frame PATH|URL] \
  [--duration SECS] [--resolution R] [--aspect W:H] [-o PATH] [--input JSON] [--no-wait] [--timeout SECS]
proxy video status <JOB_ID> [--wait] [--timeout SECS]
proxy video list [--limit N]                     # newest first, default 50
proxy video cancel <JOB_ID>
```

- **Leave a flag off to get the configured default.** `--provider`, `--model`, `--size`, `--duration`, `--resolution` and `--aspect` are sent only when given. Otherwise Proxy uses the `image.provider` / `image.model` / `video.provider` / `video.model` settings (`proxy config set video.provider fal`), then the provider's default model. Images default to `openai`; video defaults to the provider and model the registry flags (today Seedance 2.0 on fal).
- **Name the provider when a flag depends on it.** Older CLIs always sent `--provider openai`; this one does not. `--model`, `--size`, `--quality` and `--background` without `--provider` go to whatever `image.provider` names, so a model id can reach a provider that does not know it, and `--quality` / `--background` (OpenAI only) and `--size` (ignored by Google and Fireworks) are dropped without an error. When the result depends on one of them, pass `--provider` too, e.g. `--provider openai --size 1536x1024 --quality high`.
- **Model ids are the provider's own.** OpenAI images: `gpt-image-2.5-sunburst` (quality), `gpt-image-2.5-flare` (fast), `gpt-image-2`; `--quality xhigh|max` is GPT Image 2.5 only. fal images: an endpoint id such as `fal-ai/qwen-image-2.1`. Video: the id `proxy video catalog` lists for the provider, a fal endpoint id such as `bytedance/seedance-2.0/text-to-video` or a Runway model id such as `gen4.5`; the catalog comes from the registry and carries each model's price per second, durations, resolutions and aspect ratios.
- **`--size`** is `WIDTHxHEIGHT` or `auto` for OpenAI (edges a multiple of 16, at most 3840); for fal a preset such as `square_hd`, or `W:H` on fal models that take an aspect ratio. Google and Fireworks ignore it.
- **`--input`** merges provider-native fields last into the provider request, as a JSON object. Use it for anything without a flag.
- **`-o`** is a file or a directory, resolved against your shell's working directory. Without it files land in `<data dir>/images/` or `<data dir>/videos/`. With `-f human` stdout is one written path per line. The image JSON is `{provider, model, paths}` plus `size` only when you passed `--size` (older builds always echoed `1024x1024`), so do not rely on the `size` key.
- **`--image` (`image edit`, `video generate`) / `--last-frame`** take a local PNG, JPEG or WEBP of at most 20 MB; for video also an `http(s)://` URL. The CLI reads a local file and Proxy uploads it to the provider; fal uploads are publicly readable by URL. `--last-frame` needs `--image` and a model that takes first and last frames.
- **Video is a job.** `generate` prints `video job <JOB_ID> submitted (...)` on stderr as soon as the provider accepts it (the job is billed from there, per second of output), then waits. Stdout gets only the final job object, or the paths with `-f human`. `--no-wait` returns the queued job at once. After `--timeout` (default 1800s) the CLI exits 124 with the last job on stdout and the job keeps running: resume with `proxy video status <JOB_ID> --wait`. Ctrl-C only stops waiting; `proxy video cancel <JOB_ID>` cancels at the provider, and a job that already started may still be billed.
- **Exit codes:** 0 done; 1 the job failed or was cancelled, or the CLI lost track of it (see below); 2 Proxy refused the request before any job existed (no stored key, a flag the model does not take, the provider rejected the submit, an unknown job id on `status` / `cancel`), so from `video generate` exit 2 always means nothing was created; 124 `--timeout` ran out.
- **Exit 1 does not always mean the job is dead: read stderr before you resubmit.** `video job <id> failed: ...` and `was cancelled` are final. `lost track of video job <id> after 20 failed polls in a row ... the job keeps running` means Proxy kept failing or refusing the status read (an app restart, a busy database) while the billed job carried on: resume with `proxy video status <id> --wait`. `... the video job may have been submitted anyway` means the submit request died in transit (timeout, dropped connection) and the job id never came back: run `proxy video list` and look for it before retrying, or you pay twice.

### Pages (proxy.ing)

```bash
proxy page publish <PATH> --slug <SLUG> --title <TEXT> [--description TEXT] [--og-image IMAGE] \
  [--username U] [--visibility draft|link|public] [--no-warm] [--json]
proxy page list [--json]
proxy page remove <SLUG>                         # removes it from every paired Mac
```

`<PATH>` is one `.html` file or a directory with `index.html`; the page is served at `https://<username>.proxy.ing/p/<slug>/`. The `proxy-pages` skill covers the folder interface and link previews.

### proxy.ing pairing and feedback

```bash
proxy ing pair [--username U] [--no-wait]        # pair this Mac with its proxy.ing address
proxy ing status
proxy ing always-on [MACHINE | --none]           # print which Mac is always on, or pick it; a habit or party whose device is always-on runs there
proxy ing tunnel refresh [--username U]          # re-fetch this Mac's tunnel and restart cloudflared
proxy feedback submit --user-report "User's exact words" \
  --summary "Short title" --details "Observed and expected behavior" \
  [--category bug|usability|feature|performance|other] \
  [--reproduction "Steps"] [--log-excerpt "Redacted excerpt"] \
  [--screenshot /path/from/proxy-screenshot.png | --no-screenshot]
```

Use the `proxy-feedback` skill before submitting diagnostics. Proxy attaches
the authenticated device and app version automatically. When `--screenshot`
is omitted, Proxy captures its current window unless `--no-screenshot` is set.

### Agent shortcut

Any first word that is not a command group runs a party of one with that roster agent:

```bash
proxy claude "Summarize the open Moves" [--timeout SECS] [--json]
```

## Tips

- **Always check `proxy system health` first** if commands fail: Proxy may not be running.
- **`proxy party run --agents` is the fast path**: it seats, posts and prints the transcript in one call.
- **`send` triggers a full agent round**: all participants respond. This is async; poll `messages` to see responses.
- **JSON payloads must be valid JSON objects**: use single quotes around the JSON to avoid shell escaping issues.
- **Port differs in worktrees**: run `proxy work env`, or `source .worktree-env`, and use its `PROXY_PORT`. A `wt.sh` worktree gets a hashed port; only `proxy work site` worksites use `51711 + slot`.
