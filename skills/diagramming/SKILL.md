---
name: diagramming
description: "Create visual diagrams: architecture, flowcharts, sequence diagrams, infrastructure maps. Two approaches: dark-themed SVG/HTML (architecture-diagram) for polished tech-infra diagrams, and hand-drawn Excalidraw JSON for whiteboard-style sketches. Use when: drawing system architecture, cloud infrastructure, flowcharts, concept maps, or any visual diagram."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [diagrams, architecture, flowcharts, SVG, HTML, Excalidraw, visualization, infrastructure, cloud, sequence]
    related_skills: [claude-design, pretext]
---

# Diagramming

Create visual diagrams for system architecture, cloud infrastructure, flowcharts, sequence diagrams, and concept maps. Two complementary approaches: pick the right one for the job.

## Which approach?

| Need | Use | Output |
|------|-----|--------|
| Polished dark-themed tech-infra diagram (VPC, microservices, deployment) | **Architecture SVG** (below) | Standalone HTML with inline SVG |
| Hand-drawn whiteboard-style sketch (flowchart, concept map, sequence) | **Excalidraw** (below) | `.excalidraw` JSON file |
| Both: produce SVG for the polished version and Excalidraw for the editable version | Both | Two files |

**Rule of thumb:** Architecture SVG for polished infrastructure diagrams you'd put in a doc or presentation. Excalidraw for collaborative sketches you'd share and iterate on.

---

## Approach 1: Dark-Themed Architecture SVG (HTML)

Generate professional, dark-themed technical architecture diagrams as standalone HTML files with inline SVG graphics. No external tools, no API keys, and no rendering libraries: just write the HTML file and open it in a browser.

**Best suited for:**
- Software system architecture (frontend / backend / database layers)
- Cloud infrastructure (VPC, regions, subnets, managed services)
- Microservice / service-mesh topology
- Database + API map, deployment diagrams

**Look elsewhere for:**
- Hand-drawn whiteboard sketches → use Excalidraw (below)
- Animated explainers → use an animation skill

Based on [Cocoon AI's architecture-diagram-generator](https://github.com/Cocoon-AI/architecture-diagram-generator) (MIT).

### Workflow

1. User describes their system architecture (components, connections, technologies)
2. Generate the HTML file following the design system below
3. Save with `write_file` to a `.html` file (e.g. `~/architecture-diagram.html`)
4. User opens in any browser (works offline, zero dependencies)

### Color Palette (Semantic Mapping)

| Component Type | Fill (rgba) | Stroke (Hex) |
| :--- | :--- | :--- |
| **Frontend** | `rgba(8, 51, 68, 0.4)` | `#22d3ee` (cyan-400) |
| **Backend** | `rgba(6, 78, 59, 0.4)` | `#34d399` (emerald-400) |
| **Database** | `rgba(76, 29, 149, 0.4)` | `#a78bfa` (violet-400) |
| **AWS/Cloud** | `rgba(120, 53, 15, 0.3)` | `#fbbf24` (amber-400) |
| **Security** | `rgba(136, 19, 55, 0.4)` | `#fb7185` (rose-400) |
| **Message Bus** | `rgba(251, 146, 60, 0.3)` | `#fb923c` (orange-400) |
| **External** | `rgba(30, 41, 59, 0.5)` | `#94a3b8` (slate-400) |

### Typography & Background
- **Font:** JetBrains Mono (Monospace), loaded from Google Fonts
- **Sizes:** 12px (Names), 9px (Sublabels), 8px (Annotations), 7px (Tiny labels)
- **Background:** Slate-950 (`#020617`) with a subtle 40px grid pattern

### Technical Implementation

- Components are rounded rectangles (`rx="6"`) with 1.5px strokes
- Use double-rect masking (opaque bg + semi-transparent styled rect) to prevent arrows showing through
- Draw arrows *early* in the SVG so they render behind component boxes
- Arrowheads via SVG markers; security flows use dashed rose lines
- Security Groups: dashed (`4,4`) rose; Regions: large dashed (`8,4`) amber, `rx="12"`
- Standard height: 60px (services), 80-120px (large components); min 40px vertical gap
- **Legend must be outside all boundary boxes:** place at least 20px below the lowest boundary

### Template Reference

Load the full HTML template for exact structure, CSS, and SVG component examples:

```
skill_view(name="diagramming", file_path="templates/architecture-diagram-template.html")
```

The template contains working examples of every component type, arrow style, security group, region boundary, and the legend.

For the full architecture-SVG playbook (scope boundaries, output-location and preview steps, component rendering rules, connection/z-order rules, info-card pattern, output requirements), load:

```
skill_view(name="diagramming", file_path="references/architecture-svg-detail.md")
```

---

## Approach 2: Hand-Drawn Excalidraw (JSON)

Create diagrams by writing standard Excalidraw element JSON and saving as `.excalidraw` files. Drag-and-drop onto [excalidraw.com](https://excalidraw.com) for viewing and editing. No accounts and no API keys: just JSON.

**Best suited for:**
- Flowcharts, sequence diagrams, concept maps
- Whiteboard-style sketches
- Diagrams that need to be editable and shareable

### Workflow

1. Write the elements JSON (an array of Excalidraw element objects)
2. Save with `write_file` to a `.excalidraw` file
3. Optionally upload for a shareable link: `python scripts/excalidraw-upload.py ~/diagrams/my_diagram.excalidraw` (requires `pip install cryptography`)

### Excalidraw JSON Envelope

```json
{
  "type": "excalidraw",
  "version": 2,
  "source": "hermes-agent",
  "elements": [ ...your elements array here... ],
  "appState": { "viewBackgroundColor": "#ffffff" }
}
```

### Element Types (Quick Reference)

**Rectangle:** `{ "type": "rectangle", "id": "r1", "x": 100, "y": 100, "width": 200, "height": 100 }`
- Add `roundness: { "type": 3 }` for rounded corners, `backgroundColor` + `fillStyle: "solid"` for filled

**Labeled shape (CRITICAL: do NOT use `label` property):** Use container binding, where the shape needs `boundElements` listing the text, and the text needs `containerId` pointing back:
```json
{ "type": "rectangle", "id": "r1", ..., "boundElements": [{ "id": "t_r1", "type": "text" }] },
{ "type": "text", "id": "t_r1", ..., "text": "Hello", "containerId": "r1", "originalText": "Hello", "autoResize": true }
```

**Arrow:** `{ "type": "arrow", "id": "a1", "x": 300, "y": 150, "width": 200, "height": 0, "points": [[0,0],[200,0]], "endArrowhead": "arrow" }`
- Bind to shapes: `"startBinding": { "elementId": "r1", "fixedPoint": [1, 0.5] }, "endBinding": { "elementId": "r2", "fixedPoint": [0, 0.5] }`

### Drawing Order (z-order)
- Array order = z-order (first = back, last = front)
- Emit progressively: background zones → shape → its bound text → its arrows → next shape
- Always place bound text element immediately after its container shape

### Sizing Guidelines
- Minimum `fontSize`: **16** for body text, **20** for titles, **14** for secondary annotations only
- Minimum shape size: 120x60 for labeled rectangles/ellipses
- Leave 20-30px gaps between elements minimum

### Color Palette

See `references/excalidraw/colors.md` for full color tables. Quick reference:

| Use | Fill Color | Hex |
|-----|-----------|-----|
| Primary / Input | Light Blue | `#a5d8ff` |
| Success / Output | Light Green | `#b2f2bb` |
| Warning / External | Light Orange | `#ffd8a8` |
| Processing / Special | Light Purple | `#d0bfff` |
| Error / Critical | Light Red | `#ffc9c9` |
| Notes / Decisions | Light Yellow | `#fff3bf` |
| Storage / Data | Light Teal | `#c3fae8` |

### Reference Files

- **`references/excalidraw/full-guide.md`** - complete element format reference (all element types, labeled arrows, standalone text, arrow bindings with `fixedPoint`, element defaults, full sizing rules)
- **`references/excalidraw/colors.md`** - full color tables
- **`references/excalidraw/examples.md`** - larger diagram examples
- **`references/excalidraw/dark-mode.md`** - dark mode diagram configuration
- **`scripts/excalidraw-upload.py`** - upload to excalidraw.com for shareable links

### Excalidraw Pitfalls

- **Do NOT use `"label": { "text": "..." }`** on shapes: this is silently ignored. Use container binding.
- **Text contrast is CRITICAL:** never use light gray on white. Minimum: `#757575`
- **Do NOT use emoji:** they don't render in Excalidraw's font
- `x` is the LEFT edge for standalone text. To center at `cx`: `x = cx - (text.length * fontSize * 0.5) / 2`
- Always include `fontFamily: 1` (Virgil/hand-drawn font) for labeled text
