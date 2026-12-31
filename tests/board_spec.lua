package.path = "./?.lua;" .. package.path
local Board = require("src.core.board")
local Rng = require("src.core.rng")

local function mineCount(b)
  local n = 0
  for i = 1, b.cols * b.rows do if b.mine[i] then n = n + 1 end end
  return n
end

-- A hand-made 4 x 3 board. Mines at (1,1) and (4,3). Call after the first break.
local function fixed()
  local b = Board.new(4, 3, 2, 1)
  b:placeMines(2, 3) -- places random mines, then we overwrite them
  for i = 1, 12 do b.mine[i] = false; b.count[i] = 0 end
  b.mine[b:index(1, 1)] = true
  b.mine[b:index(4, 3)] = true
  for i = 1, 12 do
    if not b.mine[i] then
      local c, r = b:position(i)
      for dr = -1, 1 do for dc = -1, 1 do
        if (dc ~= 0 or dr ~= 0) and b:isMine(c + dc, r + dr) then b.count[i] = b.count[i] + 1 end
      end end
    end
  end
  b.state = "playing"
  return b
end

describe("rng", function()
  it("is repeatable for a seed and stays in range", function()
    local a, b = Rng.new(42), Rng.new(42)
    for _ = 1, 20 do
      local x = a:next()
      assert.are.equal(x, b:next())
      assert.is_true(x >= 0 and x < 1)
    end
    local n = Rng.new(7):int(5)
    assert.is_true(n >= 1 and n <= 5)
  end)
end)

describe("board", function()
  it("starts covered, unflagged and ready", function()
    local b = Board.new(8, 24, 30, 1)
    assert.is_false(b:isBroken(1, 1))
    assert.is_false(b:isFlagged(8, 24))
    assert.are.equal("ready", b.state)
  end)

  it("places the right number of mines and keeps the first tile and neighbors safe", function()
    for seed = 1, 50 do
      local b = Board.new(8, 24, 30, seed)
      b:breakTile(4, 10)
      assert.are.equal(30, mineCount(b))
      for dr = -1, 1 do for dc = -1, 1 do
        assert.is_false(b:isMine(4 + dc, 10 + dr))
      end end
      assert.is_true(b:isBroken(4, 10))
      assert.are.equal(0, b:adjacent(4, 10))
      assert.is_true(b.revealed > 1) -- zero tile opened a region
    end
  end)

  it("counts adjacent mines", function()
    local b = fixed()
    assert.are.equal(1, b:adjacent(2, 2))
    assert.are.equal(1, b:adjacent(1, 2))
    assert.are.equal(0, b:adjacent(3, 1))
    assert.are.equal(1, b:adjacent(3, 3))
  end)

  it("flood fills zero tiles and stops at numbers", function()
    local b = fixed()
    b:breakTile(3, 1) -- zero tile, opens a region
    assert.is_true(b:isBroken(4, 1))
    assert.is_true(b:isBroken(2, 1)) -- a number at the edge
    assert.is_false(b:isBroken(1, 1)) -- the mine
    assert.is_false(b:isBroken(1, 3))
  end)

  it("loses when a mine is broken and shows the other mines", function()
    local b = fixed()
    b:breakTile(1, 1)
    assert.are.equal("lost", b.state)
    assert.is_true(b:isExploded(1, 1))
    assert.is_true(b:isBroken(4, 3))
    assert.is_false(b:breakTile(2, 2)) -- no moves after the game ends
  end)

  it("wins when every safe tile is broken and flags the mines", function()
    local b = fixed()
    for r = 1, 3 do for c = 1, 4 do
      if not b:isMine(c, r) then b:breakTile(c, r) end
    end end
    assert.are.equal("won", b.state)
    assert.is_true(b:isFlagged(1, 1))
    assert.is_true(b:isFlagged(4, 3))
    assert.are.equal(0, b:minesLeft())
  end)

  it("will not break a flagged tile or flag a broken one", function()
    local b = fixed()
    b:toggleFlag(2, 2)
    assert.is_false(b:breakTile(2, 2))
    b:breakTile(3, 1)
    assert.is_false(b:toggleFlag(3, 1))
  end)

  it("toggles flags and tracks mines left", function()
    local b = fixed()
    b:toggleFlag(1, 1)
    assert.is_true(b:isFlagged(1, 1))
    assert.are.equal(1, b:minesLeft())
    b:toggleFlag(1, 1)
    assert.are.equal(2, b:minesLeft())
  end)

  it("chords a satisfied number and loses on a wrong flag", function()
    local b = fixed()
    b:breakTile(2, 2) -- number 1, next to the mine at (1,1)
    b:toggleFlag(1, 1)
    assert.is_true(b:breakTile(2, 2)) -- chord
    assert.is_true(b:isBroken(3, 3) or b:isBroken(2, 3))
    local w = fixed()
    w:breakTile(2, 2)
    w:toggleFlag(1, 2) -- wrong flag
    w:breakTile(2, 2)
    assert.are.equal("lost", w.state)
  end)

  it("does not chord when the flag count is wrong", function()
    local b = fixed()
    b:breakTile(2, 2)
    assert.is_false(b:breakTile(2, 2))
  end)

  it("ignores out-of-range tiles and bumps version only on change", function()
    local b = Board.new(8, 24, 30, 1)
    assert.is_false(b:breakTile(0, 1))
    assert.is_false(b:breakTile(9, 1))
    assert.are.equal(0, b.version)
    b:toggleFlag(1, 1)
    assert.are.equal(1, b.version)
  end)

  it("handles a mostly open board without recursion limits", function()
    local b = Board.new(200, 200, 1, 3)
    b:breakTile(100, 100)
    assert.is_true(b.revealed > 30000)
  end)
end)
