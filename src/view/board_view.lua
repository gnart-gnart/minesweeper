-- Draws the board. Reads state, never changes it.
-- Only the rows and columns inside the camera view are drawn.
local config = require("src.config")
local theme = require("src.theme")

local BoardView = {}

local function setColor(c, alphaScale)
  love.graphics.setColor(c[1], c[2], c[3], (c[4] or 1) * (alphaScale or 1))
end

-- Visible column/row range (1-based, inclusive) for the camera.
function BoardView.visibleRange(camera, viewW, viewH)
  local pitch = config.pitch
  local c1 = math.max(1, math.floor(camera.x / pitch) + 1)
  local c2 = math.min(config.cols, math.floor((camera.x + viewW) / pitch) + 1)
  local r1 = math.max(1, math.floor(camera.y / pitch) + 1)
  local r2 = math.min(config.rows, math.floor((camera.y + viewH) / pitch) + 1)
  return c1, c2, r1, r2
end

function BoardView.boardSize()
  return config.cols * config.pitch - config.gap, config.rows * config.pitch - config.gap
end

local function drawBorder()
  local b = theme.border
  local w, h = BoardView.boardSize()
  local inset = config.gap / 2 + 2 -- sits in the gap just outside the first tiles
  local x, y = -inset, -inset
  local bw, bh = w + inset * 2, h + inset * 2
  love.graphics.setLineStyle("smooth")
  -- Glow: outward rings that fade with distance.
  local steps = b.glowSize
  for i = steps, 1, -1 do
    local t = 1 - i / steps
    local a = 0.16 * t * t
    love.graphics.setColor(b.glow[1], b.glow[2], b.glow[3], a)
    love.graphics.setLineWidth(1.5)
    love.graphics.rectangle("line", x - i, y - i, bw + i * 2, bh + i * 2,
      b.radius + i, b.radius + i)
  end
  setColor(b.line)
  love.graphics.setLineWidth(1.5)
  love.graphics.rectangle("line", x, y, bw, bh, b.radius, b.radius)
end

function BoardView.draw(camera, viewW, viewH)
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)

  drawBorder()

  local t = theme.tile
  local c1, c2, r1, r2 = BoardView.visibleRange(camera, viewW, viewH)
  local size, pitch = config.tileSize, config.pitch
  love.graphics.setLineWidth(1)
  for r = r1, r2 do
    for c = c1, c2 do
      local x, y = (c - 1) * pitch, (r - 1) * pitch
      setColor(t.covered)
      love.graphics.rectangle("fill", x, y, size, size, t.radius, t.radius)
      setColor(t.coveredEdge)
      love.graphics.rectangle("line", x + 0.5, y + 0.5, size - 1, size - 1, t.radius, t.radius)
    end
  end

  love.graphics.pop()
end

return BoardView
