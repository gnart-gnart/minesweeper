-- Draws the board. Reads state, never changes it.
-- The tiles are one mesh with tile-unit texture coordinates. The GPU clips it
-- to the screen, and the shader draws the grid from those coordinates.
-- Flags, numbers and mines are drawn on top, and also feed a baked light field
-- that the tile shader samples (see src/view/lightfield.lua).
local config = require("src.config")
local theme = require("src.theme")
local LightField = require("src.view.lightfield")

local BoardView = {}

local shader, mesh, stateData, stateImage, lightData, lightImage, syncedVersion, syncedBoard
local font, fontScale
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
  -- One texel per tile. The shader reads r as "broken" and g as "exploded".
  stateData = love.image.newImageData(cols, rows)
  stateImage = love.graphics.newImage(stateData)
  stateImage:setFilter("nearest", "nearest")
  stateImage:setWrap("clampzero", "clampzero")
  -- Light field: fieldRes samples per tile, smoothed by linear filtering.
  local res = theme.emit.fieldRes
  lightData = love.image.newImageData(cols * res, rows * res)
  lightImage = love.graphics.newImage(lightData)
  lightImage:setFilter("linear", "linear")
  lightImage:setWrap("clamp", "clamp")
  syncedVersion = nil
end

-- Text is drawn sharp at any window scale: the font is built at the physical
-- size and drawn with the scale divided back out. Call after the viewport changes.
function BoardView.setScale(scale)
  if fontScale and math.abs(scale - fontScale) / fontScale < 0.01 then return end
  fontScale = scale
  font = love.graphics.newFont(math.max(8, math.floor(theme.glyph.fontSize * scale + 0.5)),
    "normal", love.graphics.getDPIScale())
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

-- Refreshes the state texture and the light field when the board changed.
local function syncState(board)
  if syncedBoard == board and syncedVersion == board.version then return end
  syncedBoard, syncedVersion = board, board.version
  for row = 1, board.rows do
    for col = 1, board.cols do
      stateData:setPixel(col - 1, row - 1,
        board:isBroken(col, row) and 1 or 0, board:isExploded(col, row) and 1 or 0, 0, 1)
    end
  end
  stateImage:replacePixels(stateData)

  local res = theme.emit.fieldRes
  local emitters = LightField.emittersFromBoard(board, theme.emit, config.tileSize)
  local field = LightField.build(emitters, board.cols, board.rows, config.tileSize, res)
  for y = 0, field.h - 1 do
    for x = 0, field.w - 1 do
      local k = (y * field.w + x) * 3
      lightData:setPixel(x, y, field.data[k + 1], field.data[k + 2], field.data[k + 3], 1)
    end
  end
  lightImage:replacePixels(lightData)
end

-- Faint additive halo made of stacked translucent circles.
local function drawHalo(cx, cy, color, radius, alpha)
  love.graphics.setBlendMode("add")
  local steps = 14
  for i = steps, 1, -1 do
    love.graphics.setColor(color[1], color[2], color[3], alpha)
    love.graphics.circle("fill", cx, cy, radius * i / steps)
  end
  love.graphics.setBlendMode("alpha")
end

-- Reddish-orange flag with a faint halo. Its light on the tiles comes from the light field.
local function drawFlag(cx, cy)
  local f = theme.flag
  drawHalo(cx, cy, f.glow, f.glowRadius, f.glowAlpha)
  love.graphics.setColor(f.pole)
  love.graphics.rectangle("fill", cx - 6, cy - 15, 2.5, 30)
  love.graphics.setColor(f.color)
  love.graphics.polygon("fill", cx - 3.5, cy - 15, cx + 15, cy - 7, cx - 3.5, cy + 1)
  love.graphics.setColor(f.pole[1], f.pole[2], f.pole[3], 0.8)
  love.graphics.rectangle("fill", cx - 10, cy + 13, 12, 2.5)
end

-- Spiked mine: a dark ball with colored spikes and a pale highlight.
local function drawMine(cx, cy, def, exploded)
  local c = def.color
  local g = theme.glyph
  drawHalo(cx, cy, c, g.haloRadius * (exploded and 1.5 or 1), g.haloAlpha * (exploded and 1.6 or 1))
  local r = exploded and 12 or 10
  love.graphics.setLineStyle("smooth")
  love.graphics.setLineWidth(2.5)
  love.graphics.setColor(c[1], c[2], c[3], 1)
  for k = 0, 7 do
    local a = k * math.pi / 4
    love.graphics.line(cx + math.cos(a) * (r - 2), cy + math.sin(a) * (r - 2),
      cx + math.cos(a) * (r + 7), cy + math.sin(a) * (r + 7))
  end
  love.graphics.setColor(0.10, 0.05, 0.14, 1)
  love.graphics.circle("fill", cx, cy, r)
  love.graphics.setLineWidth(2)
  love.graphics.setColor(c[1], c[2], c[3], 1)
  love.graphics.circle("line", cx, cy, r)
  love.graphics.setColor(1, 0.92, 0.95, 0.9)
  love.graphics.circle("fill", cx - r * 0.35, cy - r * 0.35, r * 0.22)
end

-- Number text, centered on the tile.
local function drawNumber(cx, cy, n)
  local c = theme.emit.numbers[n]
  local g = theme.glyph
  drawHalo(cx, cy, c, g.haloRadius, g.haloAlpha)
  local text = tostring(n)
  love.graphics.push()
  love.graphics.translate(cx, cy)
  love.graphics.scale(1 / fontScale)
  love.graphics.setFont(font)
  -- Brighter than the light color so it reads as the source.
  love.graphics.setColor(c[1] + (1 - c[1]) * 0.35, c[2] + (1 - c[2]) * 0.35, c[3] + (1 - c[3]) * 0.35, 1)
  love.graphics.print(text, -font:getWidth(text) / 2, -font:getHeight() / 2)
  love.graphics.pop()
end

function BoardView.draw(camera, board)
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)

  drawBorder()

  syncState(board)
  local size = config.tileSize
  local lx, ly = lightScreenPos()
  local bw, bh = BoardView.boardSize()
  shader:send("lightPos", { camera.x + lx, camera.y + ly })
  shader:send("lightHeight", theme.light.height)
  shader:send("pitch", size)
  shader:send("baseColor", theme.tile.covered)
  shader:send("brokenColor", theme.tile.broken)
  shader:send("gridSize", { config.cols, config.rows })
  shader:send("stateTex", stateImage)
  shader:send("lightTex", lightImage)
  shader:send("boardSize", { bw, bh })
  love.graphics.setShader(shader)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(mesh)
  love.graphics.setShader()

  -- Glyphs, only for rows near the view.
  local r1 = math.max(1, math.floor(camera.y / size))
  local r2 = math.min(board.rows, math.ceil((camera.y + config.logicalH) / size) + 1)
  for row = r1, r2 do
    for col = 1, board.cols do
      local cx, cy = (col - 0.5) * size, (row - 0.5) * size
      if board:isFlagged(col, row) then
        drawFlag(cx, cy)
      elseif board:isBroken(col, row) then
        if board:isMine(col, row) then
          local exploded = board:isExploded(col, row)
          drawMine(cx, cy, exploded and theme.emit.exploded or theme.emit.mine, exploded)
        else
          local n = board:adjacent(col, row)
          if n > 0 then drawNumber(cx, cy, n) end
        end
      end
    end
  end

  love.graphics.pop()
end

return BoardView
