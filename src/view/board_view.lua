-- Draws the board. Reads state, never changes it.
-- The tiles are one mesh with tile-unit texture coordinates. The GPU clips it
-- to the screen, and the shader draws the grid from those coordinates.
local config = require("src.config")
local theme = require("src.theme")

local BoardView = {}

local shader, mesh
local time = 0

function BoardView.load()
  shader = love.graphics.newShader("shaders/tile.glsl")
  local w, h = BoardView.boardSize()
  local cols, rows = config.cols, config.rows
  -- x, y, u, v, r, g, b, a. u and v count tiles, so fract(uv) is the spot in a tile.
  mesh = love.graphics.newMesh({
    { 0, 0, 0, 0, 1, 1, 1, 1 },
    { w, 0, cols, 0, 1, 1, 1, 1 },
    { w, h, cols, rows, 1, 1, 1, 1 },
    { 0, h, 0, rows, 1, 1, 1, 1 },
  }, "fan", "static")
end

function BoardView.update(dt)
  time = time + dt
end

-- Light position in logical screen coordinates. It orbits the screen center.
local function lightScreenPos()
  local l = theme.light
  local a = (time / l.period) * 2 * math.pi
  return config.logicalW / 2 + math.cos(a) * l.radius,
         config.logicalH / 2 + math.sin(a) * l.radius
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

function BoardView.draw(camera)
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)

  drawBorder()

  local size = config.tileSize
  local lx, ly = lightScreenPos()
  shader:send("lightPos", { camera.x + lx, camera.y + ly })
  shader:send("lightHeight", theme.light.height)
  shader:send("pitch", size)
  shader:send("baseColor", theme.tile.covered)
  love.graphics.setShader(shader)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(mesh)
  love.graphics.setShader()

  love.graphics.pop()
end

return BoardView
