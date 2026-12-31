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
  -- The flag is also a steady point light, handled in shaders/tile.glsl.
  light = {
    color = { 1.0, 0.36, 0.07 }, -- warm orange
    reachTiles = 4,   -- light fades to zero this many tiles away
    height = 35,      -- points above the board
    strength = 0.34,  -- subtle warmth
    max = 24,         -- must match MAX_FLAGS in the shader
  },
}

theme.border = {
  line = { 0.70, 0.60, 1.00, 0.55 },
  glow = { 0.55, 0.40, 1.00 }, -- alpha fades out with distance
  glowSize = 24,
}

return theme
