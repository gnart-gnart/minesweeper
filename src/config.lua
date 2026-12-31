-- Constants. Sizes are in logical points (see viewport.lua).
local config = {}

config.logicalW = 390
config.logicalH = 844

-- Temporarily 8 x 24 while the renderer is built. The plan is 16 x 64.
config.cols = 8
config.rows = 24

-- 8 tiles across the screen. Tiles are square and touch each other.
config.tilesAcross = 8
config.tileSize = config.logicalW / config.tilesAcross

-- Empty space around the board that the camera can show (room for the glow).
config.boardPad = 28

return config
