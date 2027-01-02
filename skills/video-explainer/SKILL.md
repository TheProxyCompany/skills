---
name: video-explainer
description: >
  Turn any topic, article, codebase, architecture, or URL into a crisp animated
  explainer video (45 to 75s target, 90s cap) in Motion (2D kinetic),
  Illustrated (editorial hand-drawn), or 3D (single-take Three.js cinema) style
  using Proxy CLI (proxy audio speech, proxy image, proxy video), HyperFrames,
  and ffmpeg with synced kinetic captions and anti-slidedeck QA. Use when asked
  to make an explainer video, animated walkthrough, or visual breakdown.
---

# Video Explainer

Turn any topic, document, codebase, or URL into a finished 1080p `30 fps` explainer video (`renders/<slug>-v1.mp4`) using Proxy's built-in CLI, HyperFrames, and `ffmpeg`. No Python virtualenvs, raw API keys, or `~/.config` dotfiles are needed: voiceover and optional generative media route natively through the running Proxy instance (Proxy Credits first, falling back to stored provider keys).

Portions of the browser stage engines (`assets/`) are adapted under the MIT License from [`petergyang/video-explainer`](https://github.com/petergyang/video-explainer) (see [`LICENSE`](LICENSE)).

## Prerequisites Check

Verify tools once before starting:

```bash
proxy system health -f human
command -v ffmpeg ffprobe jq node npx
```

Always prefix HyperFrames CLI invocations with `HYPERFRAMES_SKIP_SKILLS=1` (and pass `--skip-skills --non-interactive` if calling `hyperframes init`) so HyperFrames never writes unrequested third-party skill copies into `~/.agents/skills` or `~/.claude/skills`.

## 1. Choose Visual Style and Format

Support three visual styles (default `Motion`, `16:9` `1920x1080`, captions `on`):

1. **Motion (default):** High-energy 2D kinetic graphics, live SVG routes and data charts, multi-plane parallax camera moves, CSS 3D layer rigs, and documentary press clippings on `ExplainerStage`. Fastest to author and render.
2. **Illustrated:** Hand-drawn editorial animation with gouache, pastel, cotton-rag paper grain, `10 fps` line boil, and word-synced visemes on `StoryBrush` and `IllustratedStage`.
3. **3D:** Single-take Three.js cinema flythroughs with studio softbox PMREM reflections, HalfFloat ACES Filmic bloom, smooth C2 camera splines, and lens-facing HUD plaques on `Studio3D`. Supports solid studio forms, procedural topologies, and optional translucent cutaway housings (`cutawayShell`) or reference trajectories (`ghostVolume`) when showing internal mechanics or before-vs-after paths.

If the user already specified a style or asked to run immediately, proceed with defaults (`Motion`, `16:9`, `60 to 75s`, captions `on`). Otherwise, briefly offer the 3 styles above plus aspect ratio (`16:9`, `9:16`, or `1:1`) before building.

## 2. Research, Script, and Optional Media

Create a clean project directory `P` (for example `./<slug>` or where the user specifies) and copy the needed stage assets from this skill's `assets/` folder:

```bash
SKILL_DIR="/path/to/skills/video-explainer"
P="./how-black-holes-form"
mkdir -p "$P/assets/media" "$P/work" "$P/renders"
cp "$SKILL_DIR/assets/stage.css" "$SKILL_DIR/assets/stage.js" "$P/assets/"
# Add "$SKILL_DIR/assets/illustrated.js" for Illustrated, or "$SKILL_DIR/assets/studio3d.js" for 3D.
```

Write `$P/script.md` (your human-readable storyboard and spoken narration) and `$P/work/narration.txt` (exact spoken copy):

- **Target 45 to 75 seconds (`110 to 175` spoken words across `4 to 6` scenes; `90s` / `210` words hard cap).** Pace at ~2.3 spoken words per second. Cut tangents rather than speeding up speech.
- **Socratic Theory of Mind (`socratic-theory-of-mind`):** Model smart newly-technical teammates alongside veteran engineers: ground every technical concept in one concrete physical/causal sentence *before* naming the code identifier, drive transitions with Socratic questions (*"What breaks if we do the naive fix?"*), and ensure every diagram passes the 3-second muted purpose test (preferring `60fps` `Manim` progressive causal flows over Three.js geometric box slop).
- **Hook in 3 seconds, trace one concrete example end-to-end, and close the loop:** Open on a specific question, tension, or number that reads clearly with sound muted; follow a single packet, star, request, or dollar through every step; and answer the opening question in the final scene.
- **Write crisp spoken sentences:** Active verbs, short clauses, zero throat-clearing openers, and zero em dashes.

### Optional Plates and Diagram-Assist Media via Proxy CLI

When custom editorial plates or short physical textures genuinely ground a scene, generate them through Proxy CLI and inspect every output file with vision before using it:

```bash
# Optional custom editorial illustration or texture plate
proxy image generate "oil-painted cross-section of a collapsing stellar core, dark indigo background, no text, edge to edge" \
  --size 1536x1024 -o "$P/assets/media/core-plate.png"

# Optional 2-4s abstract physical or diagram-assist B-roll (only when needed)
proxy video generate "macro slow-motion iron filings aligning along curved magnetic field lines on dark slate, no text, no people" \
  --aspect 16:9 --duration 4 -o "$P/assets/media/field-broll.mp4"
```

**Hard guardrail:** Never generate AI talking-head presenters, synthetic human hosts, or cartoon character video slop. Let authored HyperFrames motion, diagrams, real screenshots, and clean plates carry the story.

## 3. Synthesize Voiceover (`-16 LUFS`) and Align Captions

Synthesize spoken narration with `proxy audio speech` (Proxy Credits native):

```bash
# Synthesize full narration (or synthesize per-scene WAVs and concat via ffmpeg for exact scene timestamps)
proxy audio speech \
  --model gemini-2.5-flash-preview-tts \
  --voice Kore \
  --text "@$P/work/narration.txt" \
  --response-format wav \
  --out "$P/work/voice-raw.wav"
```

*(Alternative models on `proxy audio speech`: `--model gpt-4o-mini-tts --voice alloy` with optional `--instructions`, or an ElevenLabs `--voice <VOICE_ID>`. If working completely offline without Proxy Credits, `HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes tts` synthesizes local speech.)*

Trim leading/trailing silence, pad a clean `0.25s` tail breath, and normalize loudness to **`-16 LUFS` (`TP=-1.5 dBFS`)** at `48 kHz` stereo:

```bash
ffmpeg -v error -y -i "$P/work/voice-raw.wav" \
  -af "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,apad=pad_dur=0.25,loudnorm=I=-16:TP=-1.5:LRA=11" \
  -ar 48000 -ac 2 -c:a pcm_s16le "$P/assets/mix.wav"

DUR="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$P/assets/mix.wav")"
```

Extract word-for-word timestamps with HyperFrames (`writes $P/work/transcript.json` with `{text, start, end}` per word) and build `$P/assets/explainer-data.js`:

```bash
HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes transcribe "$P/assets/mix.wav" -d "$P/work" --json
```

Read `$P/work/transcript.json` so your scene transitions (`scenes` array in `assets/explainer-data.js`) and visual cues (`stage.cue("s02", "keyword", 0.4)`) hit the exact spoken words. See [`references/styles.md`](references/styles.md) for the exact `jq` one-liner that writes `assets/explainer-data.js`.

## 4. Author the HyperFrames Composition (`index.html`)

Load [`references/styles.md`](references/styles.md) for the full engine APIs and starter `index.html` templates for **Motion**, **Illustrated**, and **3D**.

Follow five visual craft laws in every composition:

1. **Make a moving film, never slides:** One hero visual occupies `60 to 85%` of the frame and visibly transforms every `2 to 3 seconds` (camera pans/dives, live SVG stroke drawing, 3D orbital flythroughs, or morphing diagrams). Never park bullet cards or walls of text on a flat background.
2. **Short, high-contrast callouts above the caption band:** Keep on-screen labels to `1 to 4 words` (`>= 28px`, hero numbers `88 to 160px`, WCAG AA contrast) above the caption safe line (`y < 860` on `16:9`, `y < 1400` on `9:16`). In `3D`, call `studio.faceCamera(plaque)` and `studio.clampAboveCaptions(plaque)` on every tick.
3. **Word-for-word kinetic captions:** Call `.mountCaptions("#captions")` on `stage` or `studio` to render bold `2 to 5 word` caption cues with live spoken-word highlighting synced to `transcript.json`.
4. **One continuous world:** Place scenes across one continuous spatial canvas (or smooth `Studio3D` camera spline) rather than rebuilding disconnected layouts from scratch every 8 seconds.
5. **100% seek determinism:** HyperFrames renders frames out-of-order across parallel Chrome workers. Never use `Math.random()`, `Date.now()`, or `requestAnimationFrame`; drive everything from `t` via `ExplainerStage`, `IllustratedStage`, or `Studio3D` and register `window.__timelines["main"] = stage.finalize()` (or `studio.finalize()`).

Write `$P/hyperframes.json` so HyperFrames resolves local assets cleanly:

```json
{
  "$schema": "https://hyperframes.heygen.com/schema/hyperframes.json",
  "paths": { "assets": "assets" },
  "media": { "autoProxy": true }
}
```

## 5. Render, Mux, and Pass Anti-Slidedeck QA

Load [`references/qa-rubric.md`](references/qa-rubric.md) and run the full verification loop before delivering the video:

```bash
# 1. Fast ~3s pre-flight snapshot check
HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes snapshot "$P" -o "$P/work/preview" --frames 8

# 2. Render 1080p 30 fps video and mux the -16 LUFS audio track
HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes render "$P" -o "$P/work/silent.mp4" --fps 30 --quality looks
FRAMES="$(awk -v d="$DUR" 'BEGIN { printf "%d", d * 30 + 0.5 }')"
ffmpeg -v error -y -i "$P/work/silent.mp4" -i "$P/assets/mix.wav" \
  -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 256k \
  -frames:v "$FRAMES" -t "$DUR" -movflags +faststart \
  "$P/renders/<slug>-v1.mp4"

# 3. Run the 10-check automated QA gate + generate contact.jpg and opening.jpg
bash "$SKILL_DIR/scripts/qa-check.sh" "$P" "$P/renders/<slug>-v1.mp4"
```

**Mandatory visual gate:** Inspect `$P/work/qa/opening.jpg` and `$P/work/qa/contact.jpg` directly with vision (or via an independent subagent) against [`references/qa-rubric.md`](references/qa-rubric.md). If any frame reads as a static slide deck, clips text, overlaps captions, blows out 3D bloom, or looks like clip art, fix `index.html`, re-render, and re-run `qa-check.sh` until `10/10` pass and the contact sheets look sharp.

Report the final `.mp4` path, duration, integrated loudness (`LUFS`), and aspect ratio. If the user asks to share the finished video as a web link, embed it in a self-contained player page and publish via the `proxy-pages` skill.
