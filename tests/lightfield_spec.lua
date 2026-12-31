package.path = "./?.lua;" .. package.path
local LightField = require("src.view.lightfield")
local Board = require("src.core.board")

local function at(f, x, y) local k = (y * f.w + x) * 3; return f.data[k + 1], f.data[k + 2], f.data[k + 3] end

describe("lightfield", function()
  it("is brightest at the emitter and zero beyond reach", function()
    local e = { { x = 50, y = 50, color = { 1, 0.5, 0 }, strength = 0.4, reach = 100 } }
    local f = LightField.build(e, 4, 4, 100, 4) -- 16 x 16 samples, 25 pt each
    local r, g, b = at(f, 1, 1) -- sample center (37.5, 37.5), 17 pt from the emitter
    assert.is_true(r > 0.2 and r <= 0.4)
    assert.is_true(math.abs(g - r / 2) < 1e-9)
    assert.are.equal(0, b)
    assert.are.equal(0, (at(f, 15, 15)))
  end)

  it("adds overlapping lights and clamps at 1", function()
    local e = {}
    for i = 1, 5 do e[i] = { x = 50, y = 50, color = { 1, 1, 1 }, strength = 0.5, reach = 100 } end
    local f = LightField.build(e, 4, 4, 100, 4)
    assert.are.equal(1, (at(f, 1, 1)))
  end)

  it("lists flags, numbers and mines for a board", function()
    local b = Board.new(4, 3, 2, 1)
    b:placeMines(2, 3)
    for i = 1, 12 do b.mine[i] = false; b.count[i] = 0 end
    b.mine[b:index(1, 1)] = true
    b.count[b:index(2, 2)] = 1
    b.state = "playing"
    b.broken[b:index(2, 2)] = true
    b.broken[b:index(4, 3)] = true -- a zero tile, no emitter
    b:toggleFlag(1, 1)
    local emit = {
      flag = { color = { 1, 0, 0 }, strength = 0.3, reachTiles = 4 },
      mine = { color = { 1, 1, 0 }, strength = 0.3, reachTiles = 3 },
      exploded = { color = { 1, 0, 0 }, strength = 0.7, reachTiles = 5 },
      number = { strength = 0.2, reachTiles = 2 },
      numbers = { { 0, 0, 1 } },
    }
    local list = LightField.emittersFromBoard(b, emit, 10)
    assert.are.equal(2, #list)
    assert.are.equal(40, list[1].reach) -- the flag at (1,1), row-major order
    assert.are.equal(20, list[2].reach) -- the number at (2,2)
  end)
end)
