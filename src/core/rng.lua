-- Small seedable random generator (Park-Miller). Pure Lua, deterministic.
local Rng = {}
Rng.__index = Rng

local M = 2147483647

function Rng.new(seed)
  local s = math.floor(seed or 1) % M
  if s <= 0 then s = s + M - 1 end
  return setmetatable({ state = s }, Rng)
end

-- Float in [0, 1).
function Rng:next()
  self.state = (self.state * 16807) % M
  return (self.state - 1) / (M - 1)
end

-- Integer in [1, n].
function Rng:int(n)
  return math.floor(self:next() * n) + 1
end

return Rng
