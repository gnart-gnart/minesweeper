-- Single source for palette values. Colors are {r, g, b, a} in 0..1.
local theme = {}

theme.background = { 7 / 255, 4 / 255, 13 / 255 }

theme.tile = {
  radius = 9,
  covered = { 0.74, 0.66, 0.96, 0.32 }, -- translucent lavender
  coveredEdge = { 0.86, 0.80, 1.00, 0.30 },
  revealed = { 0.17, 0.10, 0.38, 1.0 }, -- dark violet / indigo (not used yet)
}

theme.border = {
  line = { 0.70, 0.60, 1.00, 0.55 },
  glow = { 0.55, 0.40, 1.00 }, -- alpha fades out with distance
  glowSize = 24,
  radius = 14,
}

return theme
