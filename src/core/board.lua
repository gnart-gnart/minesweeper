-- Board state. Pure Lua, no love.* calls.
-- Each cell is covered or broken. A covered cell may carry a flag.
-- `version` increases on every change so views know when to redraw.
local Board = {}
Board.__index = Board

function Board.new(cols, rows)
  local self = setmetatable({ cols = cols, rows = rows, version = 0 }, Board)
  self.broken = {}
  self.flagged = {}
  for i = 1, cols * rows do
    self.broken[i] = false
    self.flagged[i] = false
  end
  return self
end

function Board:index(col, row)
  if col < 1 or col > self.cols or row < 1 or row > self.rows then return nil end
  return (row - 1) * self.cols + col
end

function Board:isBroken(col, row)
  local i = self:index(col, row)
  return i ~= nil and self.broken[i]
end

function Board:isFlagged(col, row)
  local i = self:index(col, row)
  return i ~= nil and self.flagged[i]
end

-- Returns true if the tile changed. Flagged and broken tiles are left alone.
function Board:breakTile(col, row)
  local i = self:index(col, row)
  if not i or self.broken[i] or self.flagged[i] then return false end
  self.broken[i] = true
  self.version = self.version + 1
  return true
end

-- Toggles a flag on a covered tile. Returns true if the tile changed.
function Board:toggleFlag(col, row)
  local i = self:index(col, row)
  if not i or self.broken[i] then return false end
  self.flagged[i] = not self.flagged[i]
  self.version = self.version + 1
  return true
end

return Board
