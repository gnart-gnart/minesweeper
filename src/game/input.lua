-- Turns pointer events into camera drags and tile actions. No love.* calls.
-- Coordinates are logical screen points. `now` is an internal clock fed by update().
--   quick press and release  -> break the tile
--   hold still for HOLD_TIME -> flag the tile
--   move past DRAG_THRESHOLD -> scroll, never a tile action
local Input = {}
Input.__index = Input

local DRAG_THRESHOLD = 10 -- points
local HOLD_TIME = 0.25    -- seconds

-- opts: camera, cols, rows, tileSize, onBreak(col,row), onFlag(col,row)
function Input.new(opts)
  local self = setmetatable({}, Input)
  self.camera = opts.camera
  self.cols, self.rows, self.tileSize = opts.cols, opts.rows, opts.tileSize
  self.onBreak, self.onFlag = opts.onBreak, opts.onFlag
  self.now = 0
  self.press = nil
  return self
end

function Input:cellAt(x, y)
  local col = math.floor((self.camera.x + x) / self.tileSize) + 1
  local row = math.floor((self.camera.y + y) / self.tileSize) + 1
  if col < 1 or col > self.cols or row < 1 or row > self.rows then return nil end
  return col, row
end

function Input:pressed(x, y)
  if self.press then return end
  -- A press that lands on a coasting view only stops it.
  local coasting = self.camera.vx ~= 0 or self.camera.vy ~= 0
  self.camera:stop()
  self.press = {
    x = x, y = y, lastX = x, lastY = y, lastT = self.now,
    start = self.now, dragging = false, handled = coasting,
  }
end

function Input:moved(x, y)
  local p = self.press
  if not p then return end
  if not p.dragging then
    local dx, dy = x - p.x, y - p.y
    if dx * dx + dy * dy < DRAG_THRESHOLD * DRAG_THRESHOLD then return end
    p.dragging = true
    p.handled = true
    self.camera:beginDrag()
    -- Catch up on the movement made before the threshold was crossed.
    self.camera:dragBy(dx, dy, nil)
  else
    local dt = math.max(self.now - p.lastT, 1 / 240)
    self.camera:dragBy(x - p.lastX, y - p.lastY, dt)
  end
  p.lastX, p.lastY, p.lastT = x, y, self.now
end

function Input:released()
  local p = self.press
  if not p then return end
  self.press = nil
  if p.dragging then
    self.camera:endDrag()
  elseif not p.handled then
    local col, row = self:cellAt(p.x, p.y)
    if col then self.onBreak(col, row) end
  end
end

-- Right click or a similar one-shot flag action.
function Input:flagAt(x, y)
  local col, row = self:cellAt(x, y)
  if col then self.onFlag(col, row) end
end

function Input:update(dt)
  self.now = self.now + dt
  local p = self.press
  if p and not p.dragging and not p.handled and self.now - p.start >= HOLD_TIME then
    p.handled = true
    self:flagAt(p.x, p.y)
  end
end

return Input
