# Visual Styles and Engine Reference

Every explainer mounts one continuous HyperFrames HTML composition (`index.html`) backed by the browser engines in `assets/`. Copy the required assets from this skill's `assets/` directory into `<project>/assets/` before building `index.html`.

## Shared `explainer-data.js` and Caption Contract

After synthesizing voiceover and running `HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes transcribe`, write `<project>/assets/explainer-data.js` so scene boundaries and word-level timings are synchronously available on `window.__EXPLAINER_DATA__` at frame 0:

```js
window.__EXPLAINER_DATA__ = {
  width: 1920,
  height: 1080,
  fps: 30,
  duration: 64.20,
  scenes: [
    { id: "s01", start: 0.00, end: 11.40 },
    { id: "s02", start: 11.40, end: 24.80 }
  ],
  words: [
    { text: "Every", start: 0.18, end: 0.46 },
    { text: "packet", start: 0.46, end: 0.89 }
  ],
  fixes: [
    ["Wi Fi", "Wi-Fi"]
  ],
  emphasis: [
    "three-step handshake"
  ]
};
```

You can generate `assets/explainer-data.js` directly from `work/transcript.json` and `work/scenes.json` with `jq`:

```bash
jq -n \
  --argjson w 1920 --argjson h 1080 --argjson dur "$DUR" \
  --slurpfile scenes "$P/work/scenes.json" \
  --slurpfile words "$P/work/transcript.json" \
  '{width:$w, height:$h, fps:30, duration:$dur, scenes:$scenes[0], words:$words[0], fixes:[], emphasis:[]}' \
  | sed '1s/^/window.__EXPLAINER_DATA__ = /; $s/$/;/' > "$P/assets/explainer-data.js"
```

### Kinetic Captions (`mountCaptions`)

All three engines (`ExplainerStage`, `IllustratedStage`, and `Studio3D`) expose `.mountCaptions("#captions", opts)`:

- Groups `words` into bold **2 to 5 word** cues (`maxWords: 4` on `16:9` and `1:1`, `3` on `9:16`), splitting cleanly on clause punctuation and speech pauses (`>= 0.18s`).
- Highlights each word as it is spoken (`activeWord: true` by default) and applies accent pills to phrases listed in `emphasis`.
- Marks `#captions` with `data-layout-allow-caption-zone` so `hyperframes check` allows captions in the bottom band while flagging any scene callouts that intrude below the safe line (`y < 860` on `1920x1080`, `y < 1400` on `1080x1920`, `y < 860` on `1080x1080`).
- Omit `<div id="captions">` and skip `mountCaptions` when the user asks for captions off or unvoiced playback without captions.

---

## Style 1: Motion (`ExplainerStage` + `stage.css`)

Best for crisp conceptual breakdowns, system flows, economics, timelines, code/protocol mechanics, and investigative stories.

### Required head tags
```html
<link rel="stylesheet" href="assets/stage.css" />
<script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
<script src="assets/explainer-data.js"></script>
<script src="assets/stage.js"></script>
```

### Stage and camera API
- **Themes on `.st-stage`:** default dark cosmos (`.st-stage`), warm editorial paper (`.st-stage paper`), or technical blueprint (`.st-stage blueprint`).
- **Parallax backdrop:** `stage.mountBackdrop("#backdrop", { preset: "cosmos" | "paper" | "blueprint", onDraw: (ctx, t, camPose) => ... })`.
- **World coordinates:** `(0, 0)` inside `#cam` sits at horizontal center and `46%` vertical height. Place connected diagrams, routes, and cards across world space (`x: -1400..2400`, `y: -800..800`) and fly the camera between neighborhoods instead of swapping static slides.
- **Camera moves:**
  - `stage.camInit({ x: 0, y: 0, scale: 1, rot: 0 })`
  - `stage.camTo(t, { x, y, scale, rot, dur, ease })`
  - `stage.whipTo(t, { x, y, scale, rot })` (fast `expo.inOut` pan)
  - `stage.zoomThrough(t, { x, y, peakScale: 4.5, dur: 0.85, toX, toY, toScale: 1 })` (portal dive into a new spatial neighborhood)
  - `stage.shake(t, dur, intensity)`
- **Choreography helpers:**
  - `stage.drawStroke(sel, t, dur, ease)` (animates SVG `<path>`, `<line>`, `<circle>`, `<polyline>`)
  - `stage.popIn(sel, t, { fromScale, y, dur })` and `stage.fadeOut(sel, t, dur)`
  - `stage.highlightSweep(sel, t, dur)` (marker sweep across `.st-highlight`)
  - `stage.stampSlam(sel, t, { rot: -7 })` (ink slam on `.st-stamp`)
  - `stage.kineticPunch(sel, t, { fromScale })` (hero stat slam on `.st-kinetic`)
  - `stage.counter(sel, from, to, t, dur, (v) => ...)`
  - `stage.kenBurns(sel, t0, t1, { fromScale, toScale, x, y })`
  - `stage.cue("s02", "keyword", 0.4)` (returns exact timestamp when `"keyword"` is spoken inside scene `s02`, falling back to `s02.start + 0.4`)
- **CSS building blocks (`stage.css`):** `.st-badge` (`gold`, `cyan`, `crimson`, `violet`, `green`, `paper`, `ink`), `.st-kinetic` (`sm`, `lg`, `xl`), `.st-clipping` (`.st-clipping-mast`, `.st-clipping-head`, `.st-clipping-sub`), `.st-highlight`, `.st-stamp`, `.st-media-card`, `.st-quote-card`, `.st-3d-rig`, `.st-3d-layer`, `.st-phone-shell`.

### Starter `index.html` (Motion)
```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <link rel="stylesheet" href="assets/stage.css" />
  <script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
  <script src="assets/explainer-data.js"></script>
  <script src="assets/stage.js"></script>
</head>
<body style="margin:0;overflow:hidden;background:#0B1526">
  <div id="root" data-composition-id="main" data-width="1920" data-height="1080" data-fps="30" data-start="0" data-duration="24.0">
    <div class="st-stage blueprint">
      <canvas id="backdrop" class="st-backdrop" data-layout-allow-overflow></canvas>
      <div id="cam-shake" class="st-cam-shake">
        <div id="cam-pivot" class="st-cam-pivot">
          <div id="cam" class="st-cam">
            <svg width="3200" height="1600" viewBox="-1200 -800 3200 1600" style="overflow:visible" data-layout-allow-overflow>
              <path id="packet-arc" d="M -560 80 Q 120 -320 820 40" fill="none" stroke="#38bdf8" stroke-width="8" stroke-linecap="round" />
            </svg>
            <div id="client-badge" class="st-badge cyan" style="left:-560px;top:150px">CLIENT REQUEST</div>
            <div id="edge-badge" class="st-badge green" style="left:820px;top:110px">TLS HANDSHAKE</div>
            <div id="hero-stat" class="st-kinetic cyan" style="left:640px;top:-220px">1 RTT</div>
          </div>
        </div>
      </div>
      <div id="captions"></div>
    </div>
    <audio id="mix" src="assets/mix.wav" data-start="0" data-duration="24.0" data-track-index="200"></audio>
  </div>
  <script>
    const stage = ExplainerStage.create("main");
    stage.camInit({ x: -180, y: 0, scale: 1.04 }).mountBackdrop("#backdrop", { preset: "blueprint" });
    stage.popIn("#client-badge", 0.15).drawStroke("#packet-arc", 0.35, 1.2);
    stage.camTo(stage.cue("s01", "handshake", 2.0), { x: 420, y: -40, scale: 1.12, dur: 1.1 });
    stage.popIn("#edge-badge", stage.cue("s01", "handshake", 2.2));
    stage.kineticPunch("#hero-stat", stage.cue("s02", "round", 0.5));
    stage.mountCaptions("#captions");
    window.__timelines = window.__timelines || {};
    window.__timelines["main"] = stage.finalize();
  </script>
</body>
</html>
```

---

## Style 2: Illustrated (`StoryBrush` + `IllustratedStage`)

Best for human-centered stories, biology, history, physics metaphors, and `eli5` explainers. Bake textured sprites once at startup (`StoryBrush.bake` / `StoryBrush.bakeBoil`) and composite them inside `onDraw` so 30 fps renders stay crisp and fast.

### Required head tags
```html
<link rel="stylesheet" href="assets/stage.css" />
<script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
<script src="assets/explainer-data.js"></script>
<script src="assets/stage.js"></script>
<script src="assets/illustrated.js"></script>
```

### Brush and stage API
- **Sprite baking and 10 fps line boil:**
  - `StoryBrush.bake(key, w, h, (ctx, w, h, seed) => ..., seed)`
  - `StoryBrush.bakeBoil(key, 3, w, h, (ctx, w, h, frameIdx, seed) => ..., seed)`
  - `StoryBrush.pickBoil(frames, t, 10, phaseSeed)`
- **Natural media strokes and fills:**
  - `StoryBrush.paperGrain(ctx, w, h, baseHex, toothAlpha, seed)` (`#FCFBF7` cotton rag or `#0D162B` night indigo)
  - `StoryBrush.gouacheFill(ctx, pts, color, { wobble, tooth, poolColor, seed })`
  - `StoryBrush.fillPastel(ctx, pts, color, { angle, density, tooth, wobble, seed })`
  - `StoryBrush.fillStriped(ctx, pts, [colA, colB], { stripeHeight, stripeAngle, tooth, seed })`
  - `StoryBrush.crayonStroke(ctx, pts, color, width, roughness, seed)`
  - `StoryBrush.drawDryRibbon(ctx, p0, p1, p2, p3, wStart, wEnd, color, bristles, seed, { dryness })`
- **Compositor (`IllustratedStage.mount("main", "#ill-canvas")`):**
  - `stage.onDraw(({ ctx, W, H, t, scene, speech, palette, brush, safeBottomY }) => ...)`
  - `speech` provides `{ speaking, word, viseme, openness, mouthWidth, progress }` computed automatically from `window.__EXPLAINER_DATA__.words`; `stage.blinkAt(t, seed)` returns `0..1` periodic eye blinks.
  - `stage.withCamera(ctx, { x, y, scale, rot, drift, shake, t }, drawFn)`
  - `stage.pageWipe(ctx, progress, bgHex, seed)`
  - `stage.drawLabel(ctx, text, x, y, { size, bg, fg, border, rot, alpha })` (clamped above `safeBottomY`)
  - `stage.mountCaptions("#captions")` + `stage.finalize()`

### Starter `index.html` (Illustrated)
```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <link rel="stylesheet" href="assets/stage.css" />
  <script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
  <script src="assets/explainer-data.js"></script>
  <script src="assets/stage.js"></script>
  <script src="assets/illustrated.js"></script>
</head>
<body style="margin:0;overflow:hidden;background:#FCFBF7">
  <div id="root" data-composition-id="main" data-width="1920" data-height="1080" data-fps="30" data-start="0" data-duration="16.0">
    <div class="st-stage paper">
      <canvas id="ill-canvas" width="1920" height="1080" data-layout-allow-overflow style="position:absolute;inset:0;width:100%;height:100%"></canvas>
      <div id="captions"></div>
    </div>
    <audio id="mix" src="assets/mix.wav" data-start="0" data-duration="16.0" data-track-index="200"></audio>
  </div>
  <script>
    const B = StoryBrush;
    const starBoil = B.bakeBoil("star", 3, 560, 560, (g, w, h, f, seed) => {
      const pts = Array.from({ length: 28 }, (_, i) => {
        const a = (i / 28) * Math.PI * 2;
        const r = 200 + Math.sin(a * 5 + f) * 8;
        return [280 + Math.cos(a) * r, 280 + Math.sin(a) * r];
      });
      B.gouacheFill(g, pts, B.palette.sunGold, { wobble: 5, tooth: 0.4, seed });
      B.crayonStroke(g, pts.concat([pts[0]]), B.palette.charcoalInk, 5, 0.55, seed + 11);
    }, 42);

    const stage = IllustratedStage.mount("main", "#ill-canvas");
    stage.onDraw(({ ctx, W, H, t, scene }) => {
      B.paperGrain(ctx, W, H, B.palette.paperCream, 0.16, 7);
      stage.withCamera(ctx, { t, scale: 1 + 0.10 * scene.progress }, (g) => {
        g.drawImage(B.pickBoil(starBoil, t, 10), W * 0.5 - 280, H * 0.45 - 280);
      });
      stage.drawLabel(ctx, "20 SOLAR MASSES", W * 0.5, 130);
    });
    stage.mountCaptions("#captions");
    window.__timelines = window.__timelines || {};
    window.__timelines["main"] = stage.finalize();
  </script>
</body>
</html>
```

---

## Style 3: 3D (`Studio3D` + Three.js `r149`)

Best for spatial mechanics, hardware, astrophysics, networking topologies, physical systems, and architectural flythroughs. `Studio3D` configures a deterministic single-take WebGL cinema stage (`preserveDrawingBuffer: true` for exact `hf-seek` capture, procedural studio softbox PMREM reflections, HalfFloat bloom, and ACES Filmic tone mapping).

### Required head tags
```html
<link rel="stylesheet" href="assets/stage.css" />
<script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/three@0.149.0/build/three.min.js"></script>
<script src="assets/explainer-data.js"></script>
<script src="assets/stage.js"></script>
<script src="assets/studio3d.js"></script>
```

### Studio3D API
- **Stage creation:** `const studio = Studio3D.create("main", "#webgl", { background: 0x060d1d, fov: 42, bloom: { threshold: 1.05, bloomStrength: 0.42, exposure: 1.0 } })`
- **Built-in PBR materials (`studio.materials`):**
  - Solid studio surfaces: `titaniumBrushed()`, `titaniumDark()`, `chromeMirror()`, `mattePlaque()`, `sapphireGlass()`, `vaultGold()`, `emeraldCore()`, `emissiveGlow(hex, intensity)`
  - Optional spatial helpers when the topic benefits from them:
    - `cutawayShell(opts)`: translucent clearcoat housing (`depthWrite: false`) for showing internal gears, cores, chambers, or layers inside an outer shell without obscuring inner parts.
    - `ghostVolume(hex, opts)`: semi-transparent reference mesh or trajectory tube for optional counterfactual, orbital, or before-vs-after path comparisons alongside the primary geometry.
- **Camera choreography:**
  - Single spline: `studio.setCameraPath([{ t: 0, pos: [0, 1.4, 7.2], target: [0, 0.2, 0], fov: 42 }, ...])`
  - Multi-act scenes: `Studio3D.registerAct("act1", [t0, t1], (studio) => ({ group, update(t), getCameraPose(t) }))` smoothly blends camera poses across `handoffWindow` (`1.1s` default).
- **Readable 3D callouts:**
  - `const plaque = studio.makePlaque("EVENT HORIZON", { width: 3.0, bg: "#0B1326", fg: "#F8FAFC", border: "#38BDF8" })`
  - Call `studio.faceCamera(plaque)` and `studio.clampAboveCaptions(plaque)` inside `studio.onTick` so plaques stay perpendicular to the camera and never collide with bottom captions.
- **Synchronous geometry rule:** Build meshes synchronously at startup from `THREE` primitives (`TorusKnotGeometry`, `TubeGeometry`, `LatheGeometry`, `ExtrudeGeometry`, `InstancedMesh`, `BufferGeometry`) so random-access frame seeking in HyperFrames is 100% deterministic. Never use unawaited async network loaders inside `onTick`.

### Starter `index.html` (3D)
```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <link rel="stylesheet" href="assets/stage.css" />
  <script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
  <script src="https://cdn.jsdelivr.net/npm/three@0.149.0/build/three.min.js"></script>
  <script src="assets/explainer-data.js"></script>
  <script src="assets/stage.js"></script>
  <script src="assets/studio3d.js"></script>
</head>
<body style="margin:0;overflow:hidden;background:#060d1d">
  <div id="root" data-composition-id="main" data-width="1920" data-height="1080" data-fps="30" data-start="0" data-duration="16.0">
    <div class="st-stage">
      <canvas id="webgl" width="1920" height="1080" data-layout-allow-overflow style="position:absolute;inset:0;width:100%;height:100%"></canvas>
      <div id="captions"></div>
    </div>
    <audio id="mix" src="assets/mix.wav" data-start="0" data-duration="16.0" data-track-index="200"></audio>
  </div>
  <script>
    const studio = Studio3D.create("main", "#webgl");
    const core = new THREE.Mesh(new THREE.IcosahedronGeometry(1.15, 4), studio.materials.emeraldCore());
    const ring = new THREE.Mesh(new THREE.TorusGeometry(2.1, 0.08, 24, 128), studio.materials.titaniumBrushed());
    ring.rotation.x = Math.PI * 0.38;
    const plaque = studio.makePlaque("GRAVITATIONAL WELL", { width: 3.4 });
    plaque.position.set(0, 2.15, 0);
    studio.scene.add(core, ring, plaque);

    studio.setCameraPath([
      { t: 0, pos: [0.0, 1.5, 7.2], target: [0, 0.2, 0], fov: 42 },
      { t: 8, pos: [3.2, 1.1, 5.0], target: [0, 0.1, 0], fov: 38 },
      { t: 16, pos: [-2.4, 2.0, 5.8], target: [0, 0.2, 0], fov: 40 }
    ]);

    studio.onTick((t) => {
      core.rotation.y = t * 0.45;
      ring.rotation.z = t * 0.6;
      studio.faceCamera(plaque);
      studio.clampAboveCaptions(plaque);
    });
    studio.mountCaptions("#captions");
    window.__timelines = window.__timelines || {};
    window.__timelines["main"] = studio.finalize();
  </script>
</body>
</html>
```

---

## Determinism Rules (All Styles)

HyperFrames renders frames in parallel across headless Chrome workers by seeking randomly to arbitrary timestamps (`hf-seek`). Every frame `f` must be a pure function of `t`:

1. **Never use `Math.random()` or `Date.now()`.** Use `ExplainerStage.mulberry32(seed)`, `StoryBrush.mulberry32(seed)`, or `Studio3D.seededRng(seed)`.
2. **Never use `requestAnimationFrame` loops.** Drive all state inside `stage.onTick((t) => ...)`, `stage.onDraw(({ t }) => ...)`, `studio.onTick((t) => ...)`, or GSAP timelines bound via `.finalize()`.
3. **Never mix CSS `transform:` rules with GSAP `x`/`y`/`scale` tweens** on the same DOM element (use CSS `translate: -50% -50%` as `.st-badge` does, or set transforms strictly through GSAP).
4. **Mark intentional full-bleed canvases** with `data-layout-allow-overflow` so `hyperframes check` does not report false-positive viewport overflow.
