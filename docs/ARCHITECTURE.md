# Architecture plan (v0: classic minesweeper)

Stack: LÖVE 11.x (Lua). Scope: classic minesweeper only. Roguelike features come later, so the structure keeps game rules separate from rendering and input.

## Screen and viewport

Design target is a portrait iPhone. All game code works in a fixed **logical resolution** of **390 x 844** points (iPhone 14/15 size). One scale function maps logical to physical pixels.

- `conf.lua`: window 390 x 844, `highdpi = true`, `resizable = true` (desktop dev only), `msaa = 4`.
- `love.graphics.getDimensions()` is never used for layout. Layout uses the logical size.
- Scale: `s = min(winW / 390, winH / 844)`. Content is letterboxed and centered. The letterbox shows the background color, so extra area is invisible.
- Safe area: read `love.window.getSafeArea()` each resize and keep UI out of the notch and home indicator. The board scrolls under them, the HUD does not.
- Input: touch and mouse are converted to logical coordinates in one place (`src/viewport.lua`). Nothing else touches raw coordinates.

## Background

Deep inky purple, nearly black: `#07040D`, which is `(7, 4, 13) / 255`.

```lua
love.graphics.setBackgroundColor(7/255, 4/255, 13/255)
```

The color lives in `src/theme.lua` as the single source for palette values. Glass and lighting effects are drawn on top of it.

## Board, tile size and zoom

The board is 16 columns x 64 rows and scrolls in both directions.

- The view shows 8 tiles across the 390 pt width. Tiles are square, sharp-cornered and touch each other (no gap), 390 / 8 = 48.75 pt each. The full board is 780 x 3120 pt.
- Zoom range: minimum is the zoom where the full board width fits the screen (about 24 pt tiles). Maximum is about 1.5x the default (about 117 pt tiles). Zoom is anchored on the pinch center or cursor.
- The camera shows a 28 pt pad around the board. Dragging past the edge is resisted (rubber band), and a spring pulls the view back on release. Pan has momentum on release.
- Zoom is deferred. The first version has a fixed scale.
- Tile size and the 8-across default are constants in `config.lua`.

## Input

All inputs produce the same camera and game actions. `game/input.lua` tells a tap from a drag using a movement threshold of about 10 pt.

| Action | Touch | Mouse / trackpad |
|---|---|---|
| Reveal | tap | left click |
| Flag | long press, or flag-mode toggle then tap | right click, or `F` toggle |
| Chord | tap a satisfied number | click a satisfied number |
| Pan | one-finger drag | click-drag, or two-finger trackpad scroll / wheel |
| Zoom | two-finger pinch (also pans by midpoint movement) | Ctrl + wheel, `+` / `-` keys |

Notes:

- A drag that passes the threshold becomes a pan and never reveals a tile.
- LÖVE reports trackpad scrolling as `love.wheelmoved` and reports touches through `love.touchpressed`, `touchmoved` and `touchreleased`. Pinch is computed from the distance between the first two active touches. LÖVE 11 may not report a macOS trackpad pinch gesture, so Ctrl + wheel is the desktop zoom. This needs to be checked on a real Mac trackpad.

## Folder layout

```
conf.lua            window and love modules
main.lua            thin: wires love callbacks to the game
src/
  config.lua        constants (board size, mine count, logical size)
  theme.lua         colors, sizes
  viewport.lua      logical size, scale, safe area, coordinate conversion
  core/             pure Lua, no love.* calls, unit-testable
    board.lua       cells, neighbors, mine placement
    rules.lua       reveal, flood fill, flag, win/lose check
    rng.lua         seedable random
  game/
    game.lua        owns a board and state: ready, playing, won, lost
    input.lua       tap, long press, drag, pinch, wheel -> actions
  view/
    camera.lua      x/y offset, zoom, momentum, clamping
    board_view.lua  draws only the visible rows and columns
    hud.lua         mine counter, timer, flag toggle, restart
    fx.lua          shader setup and canvases
shaders/            .glsl files (glass, glow, lighting)
tests/              busted specs for src/core
```

## Data flow

```
touch/mouse -> viewport (logical coords) -> input -> game actions
game actions -> rules -> board (state changes)
board state -> board_view / hud -> shaders -> screen
```

`core/` never imports `view/` or `love`. `view/` reads state and never changes it.

## Game rules for v0

- First reveal is always safe: mines are placed after the first tap, excluding that cell and its neighbors.
- Revealing a zero cell flood-fills with an iterative queue, not recursion.
- Flag, unflag, chord (tap a satisfied number to reveal its neighbors).
- Win when all non-mine cells are revealed. Lose when a mine is revealed.
- Mine count is 150 (about 15% of 1024 cells), set in `config.lua`.

## Rendering and performance

- Cull tiles outside the camera view. At 64 rows, drawing only the visible rows and columns (about 6 x 12 at default zoom, up to 16 x 64 fully zoomed out) keeps draw calls low.
- Draw cells from one spritebatch or a single mesh, not as separate draw calls.
- Shaders are GLSL run by LÖVE on the GPU. In v0, start with one cell-glass shader and one full-screen glow pass. Add more only after measuring on a device.
- Avoid many full-screen blur passes. Mobile GPUs are fill-rate limited.
- Allocate canvases once at load and reuse them.

## Lighting from tiles

Flags, revealed numbers and mines all emit light. Per-pixel loops over 100+ lights would be too slow on phones, so `view/lightfield.lua` bakes them on the CPU whenever the board changes. Each emitter adds `color * strength * (1 - d/reach)^2` to a texture with 4 samples per tile. The tile shader samples that texture with linear filtering, so the cost per pixel does not depend on the number of lights. It takes the light direction from the texture's gradient and shades the bevel with it, like the orbiting light. Broken tiles reflect 20% as much light as covered ones. Flags reach 4 tiles, numbers 2.5, mines 3.5, the exploded mine 5 (`theme.emit`).

## Milestones

1. Project skeleton: `conf.lua`, `main.lua`, viewport scaling, background color, runs on mac and linux.
2. `core/` board and rules with tests.
3. Board drawn with flat colors, two-axis scrolling and zoom, tap to reveal and flag.
4. HUD: mine counter, timer, flag toggle, restart, win and lose screens.
5. Glass cell shader and lighting.
6. iOS and Android builds, test on real devices.

## Decisions

- Test framework: busted, for `src/core`.
- Mine count: 150.

## Open questions

- Does a macOS trackpad pinch reach LÖVE? If not, Ctrl + wheel stays as the desktop zoom.
- Exact maximum zoom.
