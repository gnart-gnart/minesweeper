-- Scroll camera. Pure Lua (no love.*), so it can be tested without LÖVE.
-- x, y is the world position of the top-left corner of the view.
-- Dragging past the edges is resisted (rubber band). On release, momentum
-- carries on and a spring pulls the view back inside the bounds.
local Camera = {}
Camera.__index = Camera

local FRICTION = 3.5        -- momentum decay per second
local SPRING = 180          -- bounce-back stiffness
local DAMPING = 25          -- bounce-back damping (a bit under critical)
local RUBBER = 60           -- drag resistance distance in points
local MAX_OVER = 140        -- hard limit on overscroll in points
local MAX_SPEED = 6000
local STOP_SPEED = 8
local FLING_WINDOW = 0.08   -- seconds a pause may last before release drops momentum

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- opts: viewW, viewH, worldW, worldH, pad
function Camera.new(opts)
  local self = setmetatable({}, Camera)
  local pad = opts.pad or 0
  self.minX, self.minY = -pad, -pad
  self.maxX = math.max(self.minX, opts.worldW + pad - opts.viewW)
  self.maxY = math.max(self.minY, opts.worldH + pad - opts.viewH)
  self.x, self.y = self.minX, self.minY
  self.vx, self.vy = 0, 0
  self.dragging = false
  self.sinceMove = 0
  return self
end

local function overscroll(pos, lo, hi)
  if pos < lo then return pos - lo end
  if pos > hi then return pos - hi end
  return 0
end

-- Move one axis by a drag delta, with resistance when already past an edge
-- and the drag pushes further out.
local function dragAxis(pos, delta, lo, hi)
  local over = overscroll(pos, lo, hi)
  local moveOut = (over < 0 and delta < 0) or (over > 0 and delta > 0)
  if moveOut then delta = delta / (1 + math.abs(over) / RUBBER) end
  local p = pos + delta
  return clamp(p, lo - MAX_OVER, hi + MAX_OVER)
end

-- dx, dy: how far the pointer moved in view points. The content follows it,
-- so the camera moves the opposite way.
function Camera:beginDrag()
  self.dragging = true
  self.vx, self.vy = 0, 0
  self.sinceMove = 0
end

-- Cancels momentum, for example when a finger lands on a coasting view.
function Camera:stop()
  self.vx, self.vy = 0, 0
end

function Camera:dragBy(dx, dy, dt)
  if not self.dragging then return end
  local px, py = self.x, self.y
  self.x = dragAxis(self.x, -dx, self.minX, self.maxX)
  self.y = dragAxis(self.y, -dy, self.minY, self.maxY)
  if dt and dt > 0 then
    local ix, iy = (self.x - px) / dt, (self.y - py) / dt
    self.vx = self.vx * 0.5 + ix * 0.5
    self.vy = self.vy * 0.5 + iy * 0.5
  end
  self.sinceMove = 0
end

function Camera:endDrag()
  self.dragging = false
  if self.sinceMove > FLING_WINDOW then self.vx, self.vy = 0, 0 end
  self.vx = clamp(self.vx, -MAX_SPEED, MAX_SPEED)
  self.vy = clamp(self.vy, -MAX_SPEED, MAX_SPEED)
end

-- Wheel or trackpad scroll. dx, dy are already in view points of content movement.
function Camera:scrollBy(dx, dy)
  if self.dragging then return end
  self.vx, self.vy = 0, 0
  self.x = dragAxis(self.x, -dx, self.minX, self.maxX)
  self.y = dragAxis(self.y, -dy, self.minY, self.maxY)
end

local function stepAxis(pos, v, lo, hi, dt)
  local over = overscroll(pos, lo, hi)
  if over ~= 0 then
    v = v + (-SPRING * over - DAMPING * v) * dt
    pos = pos + v * dt
    local o2 = overscroll(pos, lo, hi)
    if math.abs(o2) < 0.05 and math.abs(v) < 2 then
      return clamp(pos, lo, hi), 0
    end
    return clamp(pos, lo - MAX_OVER, hi + MAX_OVER), v
  end
  v = v * math.exp(-FRICTION * dt)
  if math.abs(v) < STOP_SPEED then v = 0 end
  return pos + v * dt, v
end

function Camera:update(dt)
  dt = math.min(dt, 1 / 30)
  if self.dragging then
    self.sinceMove = self.sinceMove + dt
    -- Hold position while dragging. Pull back from overscroll only on release.
    return
  end
  self.x, self.vx = stepAxis(self.x, self.vx, self.minX, self.maxX, dt)
  self.y, self.vy = stepAxis(self.y, self.vy, self.minY, self.maxY, dt)
end

-- Used by tests and drawing code.
function Camera:isSettled()
  return self.vx == 0 and self.vy == 0
    and overscroll(self.x, self.minX, self.maxX) == 0
    and overscroll(self.y, self.minY, self.maxY) == 0
end

return Camera
