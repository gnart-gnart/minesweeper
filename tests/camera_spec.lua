-- Run with busted from the repo root.
package.path = "./?.lua;" .. package.path
local Camera = require("src.view.camera")

local function new()
  return Camera.new({ viewW = 390, viewH = 844, worldW = 780, worldH = 3120, pad = 28 })
end

local function run(cam, seconds)
  for _ = 1, math.floor(seconds * 60) do cam:update(1 / 60) end
end

describe("camera", function()
  it("starts at the top-left including padding", function()
    local c = new()
    assert.are.equal(-28, c.x)
    assert.are.equal(-28, c.y)
  end)

  it("resists dragging past the edge and bounces back", function()
    local c = new()
    c:beginDrag()
    c:dragBy(0, 200, 1 / 60) -- pull down past the top
    assert.is_true(c.y < -28)
    assert.is_true(c.y > -28 - 200)
    c:endDrag()
    run(c, 3)
    assert.are.equal(-28, c.y)
    assert.is_true(c:isSettled())
  end)

  it("coasts with momentum and stays within bounds when settled", function()
    local c = new()
    c:beginDrag()
    for _ = 1, 5 do c:dragBy(0, -30, 1 / 60) end
    c:endDrag()
    local y0 = c.y
    run(c, 0.2)
    assert.is_true(c.y > y0)
    run(c, 5)
    assert.is_true(c:isSettled())
    assert.is_true(c.y >= -28 and c.y <= c.maxY)
  end)

  it("a fling at the bottom edge ends at the bottom bound", function()
    local c = new()
    c.y = c.maxY
    c:beginDrag()
    for _ = 1, 5 do c:dragBy(0, -80, 1 / 60) end
    c:endDrag()
    run(c, 5)
    assert.are.equal(c.maxY, c.y)
  end)
end)
