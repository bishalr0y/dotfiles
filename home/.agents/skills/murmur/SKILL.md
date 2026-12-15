---
name: murmur
description: Design animated backgrounds, wallpapers and hero visuals with the Murmur MCP server, then add them to a project. Use when the user mentions Murmur, asks for a background, gradient, mesh, wallpaper, hero backdrop or animated canvas, wants to tweak, screenshot, save or export a Murmur look (images, video, Open Graph, LinkedIn and other platform sizes, code), or wants text or an icon over one.
---

# Murmur

Murmur makes WebGL backgrounds: a **shape** (the base field) painted with a **palette**, graded by **tone**, then passed through a stack of **effects**. Optional **text layers** and SVG **icons** sit on top. Everything is one JSON object, the **look**.

The MCP server is named `murmur`. If its tools are missing, tell the user to connect it from the Murmur Agents page; do not invent tool calls.

## Rules that save tokens and time

1. **Pass looks back unchanged.** Tools return a compact look (defaults stripped). Hand that exact object to the next call. Never rebuild it by hand or pretty-print it into the chat.
2. **Prefer `preset` over `look`** when you start from a library preset: `{ "preset": "honey-swirl" }` costs a few bytes.
3. **One `edit` per idea.** `edit` takes every change at once (palette, tone, shape, motion, effects, order). Ten fields in one call beat ten calls.
4. **Ask `catalog` narrowly.** Use `catalog {kind}` for one kind or `catalog {ids:["grain","mosaic"]}` for just those effects' parameters. Never request every effect's parameters.
5. **Screenshot at the end, small.** One `screenshot` (edge 512) after a batch of edits, not after each edit. Raise `edge` only to inspect fine detail.
6. **Don't echo JSON to the user.** Describe the result in a sentence; use `text kind:"describe"` if you need words for it.
7. **Files go through `download`.** It returns a file name, not the file. Never fetch, base64 or click your way to an export.

## Tools

| Tool          | Use it to                                                                                                                                                       |
| ------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `library`     | Search by mood, brand color, tone, shape, effect or category. Use `similar` or `get` with a preset slug. |
| `catalog`     | Look up `shapes`, `effects`, `tone`, `motion`, `source`, `fonts`, `ascii`, `treatments`, `pictures`, `harmonies`, `devices`, `interact` or `audio`. Pass `ids` for effect parameters. |
| `explore`     | Use `random` for up to six new designs, `vary` to move on the Explore map, or `remix` for six new forms in the same palette. |
| `color`       | `palette` (generate stops), `recolor` (look by harmony + seed), `set` (explicit stops).                                                                         |
| `edit`        | Change anything: name, seed, ratio, palette, tone, shape, motion, source, interact, audio, clear, effects, order.                                                   |
| `text`        | `set` (add/edit/move), `remove`, `describe`. Returns the full `texts` array.                                                                                    |
| `picture`     | Put an SVG, base64 image or library picture in as the `source` (drawn through the shape) or an `overlay`.                                                       |
| `ascii`       | Draw new pictures and treatments with `random`, apply a named `recipe`, or tune glyphs, ink and movement with `settings`. |
| `screenshot`  | JPEG of the user's open studio canvas. With look/preset (+texts) it shows that design there first.                                                              |
| `saved`       | The user's Saved tab, full state (look plus texts and icons): `list`, `get`, `save`, `remove`.                                                                  |
| `download`    | Save a file to the user's Downloads through their open studio: `image`, `video`, `web` (exact platform sizes), `kit` (size pack zip), `code`, `ascii`.           |
| `studio_link` | A URL that opens a look (and texts) in the studio, optionally on the Export dialog.                                                                             |
| `export`      | Get a component with `react`, an ES module with `embed`, a standalone page with `html` or a static gradient with `css`. Use `json` for data and `brief` for integration notes. |
| `install`     | A published preset via the shadcn registry (`command`) or as files (`files`).                                                                                   |

## Workflow

### 1. Start from something good

- Start with the existing page. Check the brand color, type, foreground contrast, target size and motion preferences. Try `library {kind:"search",query:"warm grain",limit:4}` or rank by palette with `library {kind:"search",color:"#3462ce",tone:"dark"}`. Use `nextOffset` as the next `offset`. If a preset is close, try `library {kind:"similar",slug:"honey-swirl",limit:4}`.
- For new designs use `explore {kind:"random",seed:810,count:3,tone:"light"}`. Use light, dark or mix. One draw returns `look`, multiple draws return `looks` with up to six options. Keep the seed to reproduce that set. Pass the chosen look unchanged to the next tool.
- For ASCII try `ascii {kind:"random",category:"art",tone:"dark",seed:416,count:3}`. To keep one subject, pass `picture` with an id from `catalog {kind:"pictures",query:"solar system",limit:4}` or supply a look with an image. Find a treatment via `catalog {kind:"treatments",query:"source standard"}`, then apply it with `ascii {kind:"recipe",picture:"ring-season",name:"Postcard"}`.
- To keep a palette and compare forms, `explore {kind:"remix", preset}` returns six looks. Compare names and thumbnails where available.
- For an existing site, read the computed background, foreground and primary action colors. Use `color {kind:"match",look,site:{background:"#fafafa",text:"#18191c",accent:"#ec5422"}}` to apply the same palette as Match site in the studio.
- They saved something before: `saved {kind:"list"}`, then `saved {kind:"get", id}`.

In a connected Pro browser tab, take a fresh control snapshot after each panel change. Open Look for presets or ASCII → Picture for pictures and treatments. Press Search presets, Search pictures or Search treatments, then set the matching input and press the named Apply button. The first eight results are exposed, so narrow the query to an exact title if needed. Close search and press Done to return to the canvas. Use Undo to reverse an edit.

### 2. Shape the look

Make all changes in one `edit`:

```json
{
  "preset": "honey-swirl",
  "palette": [{ "hex": "#0b0b12", "at": 0 }, { "hex": "#3a2bd9", "at": 0.55 }, { "hex": "#f4b7ff", "at": 1 }],
  "tone": { "contrast": 1.15, "saturation": 0.9 },
  "shape": { "kind": "mesh", "params": { "distort": 0.6, "zoom": 1.2 } },
  "motion": { "animate": true, "period": 18 },
  "effects": [{ "kind": "grain", "on": true, "params": { "amount": 0.2 } }],
  "ratio": { "w": 16, "h": 9 }
}
```

- Param names and ranges come from `catalog`. Unknown names or out-of-range values are rejected with a message; fix and retry once.
- `clear: true` switches every effect off first. Turning an effect on puts it on top of the stack; `order` sets the stack explicitly (last is on top).
- `ratio` is the canvas: 16:9 for heroes, 9:16 for phone wallpapers, 1:1 for avatars and posts.

### 3. Add text and icons

`text {kind:"set", look, texts, patch}` creates a layer (no `id`) or edits one (`id`). Always pass the current `texts` back in; the tool returns the whole new array.
- **Position:** `x`, `y` are 0-1 of the canvas. `y` is the block's vertical centre. `align` decides which edge `x` holds: `left` (block grows right), `center`, `right`.
- **Size:** `size` is a fraction of the canvas's short side (0.02-0.5). Headline about 0.08-0.14, subline 0.035-0.05, small caption 0.025.
- **Font:** `font` is a catalog font id (`geist`, `inter`, `manrope`, `poppins`, `space-grotesk`, `bricolage`, `merriweather`, `playfair`, `instrument-serif`, `dm-serif`, `paper-mono`, `geist-mono`, `bebas`). `weight` snaps to the nearest weight the font has. `tracking` is in em (-0.2 to 1): tighten large headlines to about -0.03, open small caps labels to 0.08-0.15.
- **Color:** `color` is `#rrggbb`. Pick a palette stop or near-white/near-black for contrast.
- **Icons:** put a standalone `<svg ...>...</svg>` in `text`. It is sanitized (scripts, styles, images and external references removed) and drawn as an icon. `size` sets its longest side. Give shapes explicit `fill` colours; the SVG keeps its own colours and ignores `color`.
- **Moving:** `text {kind:"set", id, patch:{x:0.5, y:0.3}}`. Removing: `text {kind:"remove", id}`.

#### Snapping and layout

The studio snaps dragged text to the centre lines; match that grid so your layout looks deliberate:
- Centre lines: `x: 0.5` with `align: "center"`, and `y: 0.5`.
- Side margins: `align: "left"` at `x: 0.08`, `align: "right"` at `x: 0.92`.
- Thirds for vertical rhythm: `y` 0.33 / 0.5 / 0.67. Keep a headline and its subline on the same `x` and `align`, spaced by about 1.4× the headline `size`.
- Keep text off the busiest part of the look. Take a `screenshot` and move it if it fights the shapes.

### 4. Check it

`screenshot {look, texts}` shows the design in the user's open studio and returns what it rendered. Pass neither to capture what the user has on screen now (useful when they say "look at this").
- Screenshots are optional. With no studio open the call still succeeds: `screenshot` is null and `studio` holds a link to the design. Do not stop or retry in a loop. Finish the work with your best judgment, mention the link once so the user can check it, and say they can open Murmur in the browser if they want you to look.
- Showing a design changes the user's canvas as one undo step; tell them so the first time.
- Look for: text legibility and contrast, crowded or clipped text, banding, overly busy effects, and whether the palette fits the brief.

### 5. Save or ship

- Keep it: `saved {kind:"save", look, texts, name}` returns an id. It stores the whole state (shape, palette, effects, picture, motion, and every text and icon layer) and appears in the studio's Saved tab; opening it there restores all of it. Always pass `texts` when the design has any, or they are not saved. `saved {kind:"get", id}` gives back both, ready for `edit`, `screenshot` or `download`.
- Use `export {kind:"react", look}` for React or `export {kind:"embed", look}` for an existing HTML, Vue, Astro or Svelte page. Write the returned files, fetch the shared runtime once with `runtime.command` and save any `pictures` to their listed paths. Keep `$MURMUR_TOKEN` in the setup environment. Never put it in browser code.
- Follow `usage` for placement. Give the host a size, relative positioning and isolation. Preserve content, links, cards and controls. For an embed call `attach(section)` on mount and the returned function on teardown. Check readability, pointer input and resizing on the actual page.
- shadcn project and a published preset: `install {item}` gives the `npx shadcn add` command and the `components.json` registry entry.
- Files for the user (images, video, platform sizes, code zips, ASCII): use `download`. Never click through the studio's Export dialog yourself.

#### Downloading files

`download {kind, look, texts, ...}` shows the design in the user's open studio, renders it there on their GPU, and the browser saves it to Downloads. You get back only `{saved: "<file name>", bytes}`, never the file, so it costs almost no tokens. Pass neither look nor preset to export what is on screen now.

| kind | Options (defaults first) |
| --- | --- |
| `image` | `edge` 3840 (4K), 720, 1080, 1920, 2560, 7680 (8K) · `format` png, jpeg · `frame` false (true wraps a phone ratio in its device model) |
| `video` | `edge` 1920 (1080p), 720, 2560 (1440p), 3840 (4K) · `format` mp4, webm · `fps` 30, 24, 60 · `frame` |
| `web` | `asset` og (1200×630), favicon (zip of 16-512 px), hero, github-social, x-header, linkedin (1584×396), linkedin-page, youtube, twitch, discord, facebook, notion, call, producthunt, dribbble · `format` png, jpeg |
| `kit` | `surfaces` hero, og, header, square, story, phone (default set), plus portrait, desktop, ultrawide, tablet · `motion` false (true saves video where the place plays it) · `format` |
| `code` | `format` react (zip), html, json |
| `ascii` | `format` txt, svg (ASCII looks only) |

- Match the request to the closest kind: "OG image" is `web asset:"og"`, "LinkedIn banner" is `web asset:"linkedin"`, "4K wallpaper" is `image edge:3840`, "phone wallpaper" is `edit ratio:{w:9,h:19.5}` then `image`, "every social size" is `kit`.
- The canvas ratio decides an `image`'s or `video`'s shape. Set `ratio` with `edit` first (16:9 desktop, 9:16 story, 1:1 post). `web` and `kit` render each size at its own ratio, so no ratio change is needed.
- `status: "rendering"` means a long job (usually video) is still running in the user's tab; the browser saves it when done. Tell the user and do not call again for the same file.
- One export runs at a time per studio. If it says another is running, wait for that download first.
- With no studio open, the result has `saved: null` and a `studio` link that opens the design on the Export dialog. Give the user the link and stop; do not retry in a loop.

## Designing good backgrounds

- **Behind content, go quiet.** Lower contrast (0.85-1), moderate saturation, a slow period (15-30 s), and one texture effect (grain) at most. Busy warps and glitch belong in wallpapers, not under body text.
- **Palette:** 3-5 stops. Anchor with one dark or light stop for depth, one hero colour, one accent. `color {kind:"recolor", harmony, seed}` explores within a harmony (`analogous` is safest, `complementary` punchier, `monochrome` most refined). Match the product's brand colours when the project has them.
- **Dark UI:** start from `explore tone:"dark"` or the `dark` category; keep the brightest stop small in area.
- **Effects:** groups are surface, warp, light, print, recolor and image. Stack few: one surface or print texture, plus at most one warp or light effect. Use `order` when a texture must sit on top of a warp.
- **Motion:** `period` is seconds per seamless loop; longer feels calmer. `animate:false` for static wallpapers.
- **Cursor:** `interact {on:true, mode}` adds pointer effects (liquid, lens, comet and more in `catalog interact`). Use only for hero sections, never behind forms.
- **Sound:** `audio {on:true, mode}` moves the look to music (pulse, flow, warp, shimmer, beat in `catalog audio`). Set `trackSrc="/music/song.mp3"` in React or `TRACK_SRC` in HTML to loop a track. Without a path the background follows media playing on the page. Browsers may require a click to start audio.
- **Contrast check:** after adding text, screenshot. If text is hard to read, move it, change its colour, lower `tone.contrast`, or darken/lighten the palette stop under it.

## Errors

Every tool error says what went wrong and what to do. Follow it once. If the same error repeats, stop and tell the user what you tried. Errors never change the user's saved looks or studio unless the message says so.
