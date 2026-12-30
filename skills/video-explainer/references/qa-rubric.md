# Automated QA and Anti-Slidedeck Frame Review Rubric

Every explainer video must pass **both** the automated 10-check QA script (`scripts/qa-check.sh`) and a visual inspection of the rendered frames before the user sees it.

## 1. Fast Pre-Flight Snapshot (~3 seconds)

Before running a full 30 fps video render, capture 8 evenly spaced snapshots from the HyperFrames project to catch layout, contrast, bloom whiteout, or caption-overlap issues early:

```bash
HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes snapshot "$P" -o "$P/work/preview" --frames 8
```

Inspect a few stills or tile them into a single contact sheet with `ffmpeg` before committing to the full render.

## 2. Run the 10-Check Automated Gate (`scripts/qa-check.sh`)

After rendering `renders/<slug>-v1.mp4` and muxing the normalized `-16 LUFS` audio track, run:

```bash
bash "$SKILL_DIR/scripts/qa-check.sh" "$P" "$P/renders/<slug>-v1.mp4"
```

`qa-check.sh` writes `$P/work/qa/report.md`, `$P/work/qa/contact.jpg`, and `$P/work/qa/opening.jpg`, and verifies `10/10` objective checks:

1. **Dimensions:** matches target aspect (`1920x1080` on `16:9`, `1080x1920` on `9:16`, `1080x1080` on `1:1`).
2. **Frame rate:** `30 fps`.
3. **Audio stream:** AAC stereo audio track present.
4. **A/V sync:** video and audio durations match within `50 ms` (~1.5 frames).
5. **Duration cap:** at or under `--max-duration` (`120s` default, aiming for `60 to 75s`) plus `2.0s` grace.
6. **Integrated loudness:** `-18.0 to -14.0 LUFS` (normalized to `-16 LUFS` target; skipped with `--unvoiced`).
7. **True peak:** `<= -1.0 dBFS` (no digital clipping).
8. **Zero black gaps:** `ffmpeg blackdetect` finds zero unintended black dropouts.
9. **Upper-canvas motion liveliness:** measures frame-to-frame pixel change in the upper 80% of the viewport (excluding the bottom caption band so moving captions cannot mask a frozen slide). Fails if any stretch freezes for `>= 4.0s` or active intervals fall below `65%` on clips `>= 8s`.
10. **HyperFrames check:** `hyperframes check --json` reports `errors=0` across static lint, headless Chrome runtime errors, layout clipping, WCAG AA text contrast, and caption-zone overlap.

Fix every failed check before moving to visual review.

## 3. Mandatory Anti-Slidedeck and Anti-Clipart Frame Review

Automated pixel-diff metrics prove that pixels moved, not that the film is visually compelling. Inspect `$P/work/qa/opening.jpg` (first 3 seconds at 6 fps) and `$P/work/qa/contact.jpg` (entire film) directly with vision (or delegate to a fresh subagent given only the topic, chosen style, and contact sheets) and reject the draft if ANY answer below is **yes**:

1. **Reads like a slide deck:** Are there bullet lists, paragraphs, or static rectangular cards sitting on a flat background without a dominant moving hero visual occupying `60 to 85%` of the frame?
2. **Weak opening 15 seconds:** Does the video open on a title slide or slow text fade instead of an immediate visual hook that transforms every `2 to 3 seconds`?
3. **Generic clip art or AI presenter slop:** Does any frame contain generic flat vector clip art, stock cartoon icons, AI talking-head avatars, or uncanny AI character video?
4. **Caption or HUD collisions:** Do any labels, badges, 3D plaques, or diagram nodes overlap each other, get clipped at the viewport edge, or dip into the bottom caption band?
5. **Bloom whiteout or muddy contrast:** Are highlights blown out to unreadable white in `3D` mode (`studio.bloom.params.exposure` or `bloomStrength` too high), or do labels fail contrast against the background?
6. **Jargon mismatch:** For `Audience: general` or `eli5`, do on-screen callouts leak raw file paths, internal variable names, stack traces, or unexplained acronyms?

If any answer is **yes**, revise the scene choreography in `index.html`, re-render, re-run `qa-check.sh`, and re-inspect `contact.jpg` and `opening.jpg` until clean.
