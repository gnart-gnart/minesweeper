-- Single source for palette values. Colors are {r, g, b, a} in 0..1.
local theme = {}

theme.background = { 7 / 255, 4 / 255, 13 / 255 }

theme.tile = {
  covered = { 0.68, 0.52, 1.00, 0.25 }, -- translucent lavender, more saturated
  broken = { 0.17, 0.135, 0.26 }, -- dark, desaturated indigo
}

-- Light that orbits the screen center (logical points) from outside the screen.
theme.light = {
  radius = 620, -- larger than the screen's half-diagonal (~465), so the light is never on screen
  period = 10, -- seconds per orbit
  height = 260,
}

theme.flag = {
  color = { 1.0, 0.42, 0.12 },  -- reddish orange
  pole = { 1.0, 0.78, 0.55 },
  glow = { 1.0, 0.30, 0.05 }, -- subtle additive halo
  glowRadius = 28,
  glowAlpha = 0.012,
}

-- Things that light the board. Baked into the light field (see src/view/lightfield.lua).
-- Reach is in tiles. The light fades to zero at that distance.
theme.emit = {
  flag = { color = { 1.0, 0.36, 0.07 }, strength = 0.34, reachTiles = 4 },
  number = { strength = 0.26, reachTiles = 2.5 },
  numbers = {
    { 0.35, 0.65, 1.00 }, -- 1 blue
    { 0.35, 0.90, 0.50 }, -- 2 green
    { 1.00, 0.30, 0.32 }, -- 3 red
    { 0.65, 0.45, 1.00 }, -- 4 violet
    { 1.00, 0.40, 0.80 }, -- 5 pink
    { 0.30, 0.90, 0.90 }, -- 6 cyan
    { 1.00, 0.95, 0.60 }, -- 7 pale yellow
    { 0.90, 0.90, 0.95 }, -- 8 white
  },
  mine = { color = { 0.95, 0.25, 0.50 }, strength = 0.36, reachTiles = 3.5 },
  exploded = { color = { 1.0, 0.15, 0.10 }, strength = 0.70, reachTiles = 5 },
  fieldRes = 4, -- light field samples per tile
}

theme.glyph = {
  fontSize = 30,   -- logical points
  haloRadius = 24,
  haloAlpha = 0.010,
}

theme.border = {
  line = { 0.70, 0.60, 1.00, 0.55 },
  glow = { 0.55, 0.40, 1.00 }, -- alpha fades out with distance
  glowSize = 24,
}

return theme
