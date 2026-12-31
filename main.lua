local config = require("src.config")
local theme = require("src.theme")
local viewport = require("src.viewport")
local Camera = require("src.view.camera")
local BoardView = require("src.view.board_view")

local camera
local mouseDown = false
local activeTouch = nil

-- Open large on big monitors. The logical screen scales up to fit the window.
local function sizeWindow()
  local scale = config.windowScale
  if not scale then
    local _, dh = love.window.getDesktopDimensions()
    scale = math.max(1, math.min(config.maxStartScale, (dh * 0.85) / config.logicalH))
  end
  local w = math.floor(config.logicalW * scale)
  local h = math.floor(config.logicalH * scale)
  love.window.updateMode(w, h, { resizable = true })
  local dw, dh = love.window.getDesktopDimensions()
  love.window.setPosition(math.floor((dw - w) / 2), math.floor((dh - h) / 2))
end

function love.load()
  sizeWindow()
  love.graphics.setBackgroundColor(theme.background)
  viewport.resize(love.graphics.getDimensions())
  BoardView.load()
  local bw, bh = BoardView.boardSize()
  camera = Camera.new({
    viewW = config.logicalW, viewH = config.logicalH,
    worldW = bw, worldH = bh, pad = config.boardPad,
  })
end

function love.resize(w, h)
  viewport.resize(w, h)
end

function love.update(dt)
  camera:update(dt)
  BoardView.update(dt)
end

function love.draw()
  viewport.attach()
  BoardView.draw(camera)
  viewport.detach()
end

-- Mouse. Touches also fire mouse events on desktop builds, so skip those.
function love.mousepressed(_, _, button, istouch)
  if istouch or button ~= 1 then return end
  mouseDown = true
  camera:beginDrag()
end

function love.mousemoved(_, _, dx, dy, istouch)
  if istouch or not mouseDown then return end
  dx, dy = viewport.deltaToLogical(dx, dy)
  camera:dragBy(dx, dy, love.timer.getDelta())
end

function love.mousereleased(_, _, button, istouch)
  if istouch or button ~= 1 or not mouseDown then return end
  mouseDown = false
  camera:endDrag()
end

-- Wheel and trackpad two-finger scroll.
local WHEEL_STEP = 40
function love.wheelmoved(x, y)
  camera:scrollBy(-x * WHEEL_STEP, y * WHEEL_STEP)
end

-- Touch: the first finger scrolls.
function love.touchpressed(id)
  if activeTouch then return end
  activeTouch = id
  camera:beginDrag()
end

function love.touchmoved(id, _, _, dx, dy)
  if id ~= activeTouch then return end
  -- Touch deltas are normalized 0..1 of the window.
  local w, h = love.graphics.getDimensions()
  dx, dy = viewport.deltaToLogical(dx * w, dy * h)
  camera:dragBy(dx, dy, love.timer.getDelta())
end

function love.touchreleased(id)
  if id ~= activeTouch then return end
  activeTouch = nil
  camera:endDrag()
end
