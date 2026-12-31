-- Draws the board. Reads state, never changes it.
-- Only the rows and columns inside the camera view are drawn.
local config = require("src.config")
local theme = require("src.theme")

local BoardView = {}

local shader
local time = 0

function BoardView.load()
  shader = love.graphics.newShader("shaders/tile.glsl")
end

function BoardView.update(dt)
  time = time + dt
end

-- Light position in logical screen coordinates. It orbits the screen center.
local function lightScreenPos()
  local l = theme.light
  local a = (time / l.period) * 2 * math.pi
  return config.logicalW / 2 + math.cos(a) * l.radiusX,
         config.logicalH / 2 + math.sin(a) * l.radiusY
end

-- Visible column/row range (1-based, inclusive) for the camera.
function BoardView.visibleRange(camera, viewW, viewH)
  local size = config.tileSize
  local c1 = math.max(1, math.floor(camera.x / size) + 1)
  local c2 = math.min(config.cols, math.floor((camera.x + viewW) / size) + 1)
  local r1 = math.max(1, math.floor(camera.y / size) + 1)
  local r2 = math.min(config.rows, math.floor((camera.y + viewH) / size) + 1)
  return c1, c2, r1, r2
end

function BoardView.boardSize()
  return config.cols * config.tileSize, config.rows * config.tileSize
end

local function drawBorder()
  local b = theme.border
  local w, h = BoardView.boardSize()
  local inset = 2
  local x, y = -inset, -inset
  local bw, bh = w + inset * 2, h + inset * 2
  love.graphics.setLineStyle("smooth")
  -- Glow: outward rings that fade with distance.
  local steps = b.glowSize
  for i = steps, 1, -1 do
    local t = 1 - i / steps
    love.graphics.setColor(b.glow[1], b.glow[2], b.glow[3], 0.16 * t * t)
    love.graphics.setLineWidth(1.5)
    love.graphics.rectangle("line", x - i, y - i, bw + i * 2, bh + i * 2)
  end
  love.graphics.setColor(b.line)
  love.graphics.setLineWidth(1.5)
  love.graphics.rectangle("line", x, y, bw, bh)
end

function BoardView.draw(camera, viewW, viewH)
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)

  drawBorder()

  local c1, c2, r1, r2 = BoardView.visibleRange(camera, viewW, viewH)
  local size = config.tileSize
  local lx, ly = lightScreenPos()
  shader:send("lightPos", { camera.x + lx, camera.y + ly })
  shader:send("lightHeight", theme.light.height)
  shader:send("pitch", size)
  shader:send("baseColor", theme.tile.covered)
  love.graphics.setShader(shader)
  love.graphics.setColor(1, 1, 1, 1)
  -- All visible tiles share one rectangle. The shader finds each tile.
  love.graphics.rectangle("fill", (c1 - 1) * size, (r1 - 1) * size,
    (c2 - c1 + 1) * size, (r2 - r1 + 1) * size)
  love.graphics.setShader()

  love.graphics.pop()
end

return BoardView
