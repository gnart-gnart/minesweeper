-- Board state and rules. Pure Lua, no love.* calls.
-- A tile is covered or broken (revealed). A covered tile may carry a flag.
-- Mines are placed on the first break so that tile and its neighbors are safe.
-- `version` increases on every change so views know when to redraw.
-- state: "ready" (nothing broken yet), "playing", "won", "lost".
local Rng = require("src.core.rng")

local Board = {}
Board.__index = Board

-- cols, rows, mines: counts. seed: optional number for repeatable boards.
function Board.new(cols, rows, mines, seed)
  local self = setmetatable({
    cols = cols, rows = rows, mines = mines or 0,
    version = 0, state = "ready", revealed = 0, flags = 0,
    exploded = nil, -- index of the mine that was broken
    rng = Rng.new(seed or os.time()),
  }, Board)
  self.broken, self.flagged, self.mine, self.count = {}, {}, {}, {}
  for i = 1, cols * rows do
    self.broken[i], self.flagged[i], self.mine[i], self.count[i] = false, false, false, 0
  end
  return self
end

function Board:index(col, row)
  if col < 1 or col > self.cols or row < 1 or row > self.rows then return nil end
  return (row - 1) * self.cols + col
end

function Board:position(i)
  return (i - 1) % self.cols + 1, math.floor((i - 1) / self.cols) + 1
end

function Board:isBroken(col, row)
  local i = self:index(col, row)
  return i ~= nil and self.broken[i]
end

function Board:isFlagged(col, row)
  local i = self:index(col, row)
  return i ~= nil and self.flagged[i]
end

function Board:isMine(col, row)
  local i = self:index(col, row)
  return i ~= nil and self.mine[i]
end

-- Number of mines next to a tile. Only meaningful once mines are placed.
function Board:adjacent(col, row)
  local i = self:index(col, row)
  return i and self.count[i] or 0
end

function Board:isExploded(col, row)
  return self.exploded ~= nil and self.exploded == self:index(col, row)
end

function Board:isOver()
  return self.state == "won" or self.state == "lost"
end

function Board:minesLeft()
  return self.mines - self.flags
end

local function forNeighbors(self, col, row, fn)
  for dr = -1, 1 do
    for dc = -1, 1 do
      if dc ~= 0 or dr ~= 0 then
        local i = self:index(col + dc, row + dr)
        if i then fn(i, col + dc, row + dr) end
      end
    end
  end
end

-- Places mines anywhere except the given tile and its neighbors.
function Board:placeMines(safeCol, safeRow)
  local safe = { [self:index(safeCol, safeRow)] = true }
  forNeighbors(self, safeCol, safeRow, function(i) safe[i] = true end)
  local candidates = {}
  for i = 1, self.cols * self.rows do
    if not safe[i] then candidates[#candidates + 1] = i end
  end
  self.mines = math.min(self.mines, #candidates)
  for k = 1, self.mines do -- partial Fisher-Yates shuffle
    local j = k + self.rng:int(#candidates - k + 1) - 1
    candidates[k], candidates[j] = candidates[j], candidates[k]
    self.mine[candidates[k]] = true
  end
  for i = 1, self.cols * self.rows do
    if not self.mine[i] then
      local c, r = self:position(i)
      local n = 0
      forNeighbors(self, c, r, function(j) if self.mine[j] then n = n + 1 end end)
      self.count[i] = n
    end
  end
end

-- Breaks tiles starting at index i. Zero tiles open their neighbors.
-- Uses a queue, not recursion, so a large open area cannot overflow the stack.
function Board:floodReveal(i)
  local queue, head = { i }, 1
  while head <= #queue do
    local cur = queue[head]
    head = head + 1
    if not self.broken[cur] and not self.flagged[cur] and not self.mine[cur] then
      self.broken[cur] = true
      self.revealed = self.revealed + 1
      if self.count[cur] == 0 then
        local c, r = self:position(cur)
        forNeighbors(self, c, r, function(j)
          if not self.broken[j] and not self.flagged[j] then queue[#queue + 1] = j end
        end)
      end
    end
  end
end

function Board:lose(i)
  self.state = "lost"
  self.exploded = i
  for k = 1, self.cols * self.rows do
    if self.mine[k] and not self.flagged[k] then self.broken[k] = true end
  end
end

function Board:win()
  self.state = "won"
  for k = 1, self.cols * self.rows do
    if self.mine[k] and not self.flagged[k] then
      self.flagged[k] = true
      self.flags = self.flags + 1
    end
  end
end

-- Breaks a tile. On a broken number whose flags match its count, breaks the
-- unflagged neighbors instead (chord). Returns true if anything changed.
function Board:breakTile(col, row)
  local i = self:index(col, row)
  if not i or self:isOver() then return false end
  if self.broken[i] then return self:chord(col, row) end
  if self.flagged[i] then return false end

  if self.state == "ready" then
    self:placeMines(col, row)
    self.state = "playing"
  end

  if self.mine[i] then
    self:lose(i)
  else
    self:floodReveal(i)
    if self.revealed == self.cols * self.rows - self.mines then self:win() end
  end
  self.version = self.version + 1
  return true
end

function Board:chord(col, row)
  local i = self:index(col, row)
  if not self.broken[i] or self.count[i] == 0 then return false end
  local flagged = 0
  forNeighbors(self, col, row, function(j) if self.flagged[j] then flagged = flagged + 1 end end)
  if flagged ~= self.count[i] then return false end
  local targets = {}
  forNeighbors(self, col, row, function(j, c, r)
    if not self.broken[j] and not self.flagged[j] then targets[#targets + 1] = { c, r } end
  end)
  if #targets == 0 then return false end
  for _, t in ipairs(targets) do self:breakTile(t[1], t[2]) end
  return true
end

-- Toggles a flag on a covered tile. Returns true if the tile changed.
function Board:toggleFlag(col, row)
  local i = self:index(col, row)
  if not i or self.broken[i] or self:isOver() then return false end
  self.flagged[i] = not self.flagged[i]
  self.flags = self.flags + (self.flagged[i] and 1 or -1)
  self.version = self.version + 1
  return true
end

return Board
