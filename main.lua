local config = require("src.config")
local theme = require("src.theme")
local viewport = require("src.viewport")
local Camera = require("src.view.camera")
local BoardView = require("src.view.board_view")
local Board = require("src.core.board")
local Input = require("src.game.input")

local camera, board, input
local overFor = 0      -- seconds since the game ended
local lastTitle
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

local function newGame()
  board = Board.new(config.cols, config.rows, config.mines)
  overFor = 0
end

local STATUS = { ready = "tap to start", playing = "", won = "you win! tap to restart", lost = "boom! tap to restart" }

-- Until there is a HUD, the window title shows mines left and the state.
local function updateTitle()
  local title = string.format("Minesweeper | mines left %d %s", board:minesLeft(), STATUS[board.state])
  if title ~= lastTitle then
    lastTitle = title
    love.window.setTitle(title)
  end
end

function love.load()
  sizeWindow()
  love.graphics.setBackgroundColor(theme.background)
  viewport.resize(love.graphics.getDimensions())
  BoardView.load()
  BoardView.setScale(viewport.scale)
  local bw, bh = BoardView.boardSize()
  camera = Camera.new({
    viewW = config.logicalW, viewH = config.logicalH,
    worldW = bw, worldH = bh, pad = config.boardPad,
  })
  newGame()
  input = Input.new({
    camera = camera,
    cols = config.cols, rows = config.rows, tileSize = config.tileSize,
    onBreak = function(c, r)
      -- After a win or loss, a tap (not right away) starts a new game.
      if board:isOver() then
        if overFor > 0.6 then newGame() end
      else
        board:breakTile(c, r)
      end
    end,
    onFlag = function(c, r) board:toggleFlag(c, r) end,
  })
end

function love.resize(w, h)
  viewport.resize(w, h)
  BoardView.setScale(viewport.scale)
end

function love.update(dt)
  input:update(dt)
  camera:update(dt)
  BoardView.update(dt)
  overFor = board:isOver() and overFor + dt or 0
  updateTitle()
end

function love.keypressed(key)
  if key == "r" then newGame() end
end

function love.draw()
  viewport.attach()
  BoardView.draw(camera, board)
  viewport.detach()
end

-- Mouse. Touches also fire mouse events on desktop builds, so skip those.
-- Left click breaks, right click flags, left drag scrolls.
function love.mousepressed(x, y, button, istouch)
  if istouch then return end
  local lx, ly = viewport.toLogical(x, y)
  if button == 1 then
    mouseDown = true
    input:pressed(lx, ly)
  elseif button == 2 then
    input:flagAt(lx, ly)
  end
end

function love.mousemoved(x, y, _, _, istouch)
  if istouch or not mouseDown then return end
  input:moved(viewport.toLogical(x, y))
end

function love.mousereleased(_, _, button, istouch)
  if istouch or button ~= 1 or not mouseDown then return end
  mouseDown = false
  input:released()
end

-- Wheel and trackpad two-finger scroll.
local WHEEL_STEP = 40
function love.wheelmoved(x, y)
  camera:scrollBy(-x * WHEEL_STEP, y * WHEEL_STEP)
end

-- Touch: the first finger drives taps, holds and scrolling.
-- Touch coordinates are normalized 0..1 of the window.
local function touchToLogical(x, y)
  local w, h = love.graphics.getDimensions()
  return viewport.toLogical(x * w, y * h)
end

function love.touchpressed(id, x, y)
  if activeTouch then return end
  activeTouch = id
  input:pressed(touchToLogical(x, y))
end

function love.touchmoved(id, x, y)
  if id ~= activeTouch then return end
  input:moved(touchToLogical(x, y))
end

function love.touchreleased(id)
  if id ~= activeTouch then return end
  activeTouch = nil
  input:released()
end
