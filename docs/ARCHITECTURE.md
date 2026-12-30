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

## Board and touch size

The board is 16 x 64 cells. Assumed orientation: 16 columns, 64 rows, scrolling vertically. At 390 pt wide with 8 pt side margins, each cell is about 23 pt. Apple recommends 44 pt tap targets, so plain tapping will be error-prone. Options to settle before building input:

1. Pinch zoom with a minimum cell size around 23 pt and a maximum around 44 pt.
2. A flag-mode toggle button, instead of long-press, to reduce mis-taps.
3. Landscape 64 x 16 (rejected for now, since the viewport is portrait).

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
    input.lua       tap, long press, drag, pinch -> game actions
  view/
    camera.lua      vertical scroll offset, momentum, clamping, zoom
    board_view.lua  draws only the visible rows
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
- Mine count to be decided (suggested start: about 15% of 1024 cells, so 150).

## Rendering and performance

- Cull rows outside the camera view. At 64 rows, drawing only 15 to 25 visible rows keeps draw calls low.
- Draw cells from one spritebatch or a single mesh, not as separate draw calls.
- Shaders are GLSL run by LÖVE on the GPU. In v0, start with one cell-glass shader and one full-screen glow pass. Add more only after measuring on a device.
- Avoid many full-screen blur passes. Mobile GPUs are fill-rate limited.
- Allocate canvases once at load and reuse them.

## Milestones

1. Project skeleton: `conf.lua`, `main.lua`, viewport scaling, background color, runs on mac and linux.
2. `core/` board and rules with tests.
3. Board drawn with flat colors, vertical scrolling, tap to reveal and flag.
4. HUD: mine counter, timer, flag toggle, restart, win and lose screens.
5. Glass cell shader and lighting.
6. iOS and Android builds, test on real devices.

## Open questions

- Confirm 16 columns by 64 rows with vertical scroll.
- Zoom or fixed cell size?
- Mine count or density?
- Test framework: busted (needs a Lua install on both dev machines) or a small in-repo runner.
