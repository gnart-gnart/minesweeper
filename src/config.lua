-- Constants. Sizes are in logical points (see viewport.lua).
local config = {}

config.logicalW = 390
config.logicalH = 844

config.cols = 16
config.rows = 64

-- 8 tiles across the screen, gaps included: pitch = tile + gap.
config.tilesAcross = 8
config.gap = 6
config.pitch = config.logicalW / config.tilesAcross
config.tileSize = config.pitch - config.gap

-- Empty space around the board that the camera can show (room for the glow).
config.boardPad = 28

return config
