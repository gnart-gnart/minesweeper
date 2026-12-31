-- Draws the board. Reads state, never changes it.
-- The tiles are one mesh with tile-unit texture coordinates. The GPU clips it
-- to the screen, and the shader draws the grid from those coordinates.
local config = require("src.config")
local theme = require("src.theme")

local BoardView = {}

local unpack = table.unpack or unpack

local shader, mesh, stateData, stateImage, stateVersion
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
  -- One texel per tile. The shader reads r as "broken".
  stateData = love.image.newImageData(cols, rows)
  stateImage = love.graphics.newImage(stateData)
  stateImage:setFilter("nearest", "nearest")
  stateImage:setWrap("clampzero", "clampzero")
  stateVersion = nil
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

local function syncState(board)
  if stateVersion == board.version then return end
  stateVersion = board.version
  for row = 1, board.rows do
    for col = 1, board.cols do
      stateData:setPixel(col - 1, row - 1, board:isBroken(col, row) and 1 or 0, 0, 0, 1)
    end
  end
  stateImage:replacePixels(stateData)
end

-- Reddish-orange flag with a faint halo. Its light on the tiles comes from the tile shader.
local function drawFlag(cx, cy)
  local f = theme.flag
  -- Subtle additive halo: stacked translucent circles.
  love.graphics.setBlendMode("add")
  local steps = 14
  for i = steps, 1, -1 do
    love.graphics.setColor(f.glow[1], f.glow[2], f.glow[3], f.glowAlpha)
    love.graphics.circle("fill", cx, cy, f.glowRadius * i / steps)
  end
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(f.pole)
  love.graphics.rectangle("fill", cx - 6, cy - 15, 2.5, 30)
  love.graphics.setColor(f.color)
  love.graphics.polygon("fill", cx - 3.5, cy - 15, cx + 15, cy - 7, cx - 3.5, cy + 1)
  love.graphics.setColor(f.pole[1], f.pole[2], f.pole[3], 0.8)
  love.graphics.rectangle("fill", cx - 10, cy + 13, 12, 2.5)
end

-- Flags that can light the visible area, nearest to the view center first,
-- capped at the shader's limit. Returns a list of {x, y} in board points.
local function visibleFlagLights(camera, board, reach)
  local size = config.tileSize
  local cx, cy = camera.x + config.logicalW / 2, camera.y + config.logicalH / 2
  local found = {}
  for row = 1, board.rows do
    for col = 1, board.cols do
      if board:isFlagged(col, row) then
        local x, y = (col - 0.5) * size, (row - 0.5) * size
        local inX = x > camera.x - reach and x < camera.x + config.logicalW + reach
        local inY = y > camera.y - reach and y < camera.y + config.logicalH + reach
        if inX and inY then
          found[#found + 1] = { x, y, (x - cx) ^ 2 + (y - cy) ^ 2 }
        end
      end
    end
  end
  table.sort(found, function(a, b) return a[3] < b[3] end)
  local lights = {}
  for i = 1, theme.flag.light.max do
    local f = found[i]
    lights[i] = f and { f[1], f[2] } or { 0, 0 }
  end
  return lights, math.min(#found, theme.flag.light.max)
end

function BoardView.draw(camera, board)
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)

  drawBorder()

  syncState(board)
  local size = config.tileSize
  local lx, ly = lightScreenPos()
  shader:send("lightPos", { camera.x + lx, camera.y + ly })
  shader:send("lightHeight", theme.light.height)
  shader:send("pitch", size)
  shader:send("baseColor", theme.tile.covered)
  shader:send("brokenColor", theme.tile.broken)
  shader:send("gridSize", { config.cols, config.rows })
  shader:send("stateTex", stateImage)
  local fl = theme.flag.light
  local reach = fl.reachTiles * size
  local lights, count = visibleFlagLights(camera, board, reach)
  shader:send("flagPos", unpack(lights))
  shader:send("flagCount", count)
  shader:send("flagColor", fl.color)
  shader:send("flagReach", reach)
  shader:send("flagHeight", fl.height)
  shader:send("flagStrength", fl.strength)
  love.graphics.setShader(shader)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(mesh)
  love.graphics.setShader()

  for row = 1, board.rows do
    for col = 1, board.cols do
      if board:isFlagged(col, row) then
        drawFlag((col - 0.5) * size, (row - 0.5) * size)
      end
    end
  end

  love.graphics.pop()
end

return BoardView
