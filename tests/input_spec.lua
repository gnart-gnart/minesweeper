package.path = "./?.lua;" .. package.path
local Camera = require("src.view.camera")
local Input = require("src.game.input")

local function setup()
  local cam = Camera.new({ viewW = 390, viewH = 844, worldW = 390, worldH = 1170, pad = 28 })
  cam.x, cam.y = 0, 0
  local log = {}
  local input = Input.new({
    camera = cam, cols = 8, rows = 24, tileSize = 48.75,
    onBreak = function(c, r) log[#log + 1] = "break " .. c .. "," .. r end,
    onFlag = function(c, r) log[#log + 1] = "flag " .. c .. "," .. r end,
  })
  return input, cam, log
end

describe("input", function()
  it("breaks the tile under a quick tap", function()
    local input, _, log = setup()
    input:pressed(60, 60)
    input:update(0.05)
    input:released()
    assert.are.equal("break 2,2", log[1])
    assert.are.equal(1, #log)
  end)

  it("flags after a short hold and does not break on release", function()
    local input, _, log = setup()
    input:pressed(10, 10)
    input:update(0.1)
    assert.are.equal(0, #log)
    input:update(0.2)
    input:released()
    assert.are.equal("flag 1,1", log[1])
    assert.are.equal(1, #log)
  end)

  it("scrolls on drag without touching tiles", function()
    local input, cam, log = setup()
    input:pressed(100, 300)
    input:update(0.02)
    input:moved(100, 250)
    input:update(0.02)
    input:moved(100, 200)
    input:update(0.5)
    input:released()
    assert.are.equal(0, #log)
    assert.is_true(cam.y > 0)
  end)

  it("a small wobble still counts as a tap", function()
    local input, _, log = setup()
    input:pressed(60, 60)
    input:moved(64, 62)
    input:released()
    assert.are.equal("break 2,2", log[1])
  end)

  it("a press that stops a coasting view does nothing", function()
    local input, cam, log = setup()
    cam.vy = 500
    input:pressed(60, 60)
    input:released()
    assert.are.equal(0, #log)
    assert.are.equal(0, cam.vy)
  end)

  it("takes scroll offset into account and ignores presses off the board", function()
    local input, cam, log = setup()
    cam.y = 100
    input:pressed(10, 10)
    input:released()
    assert.are.equal("break 1,3", log[1])
    cam.x, cam.y = -28, -28
    input:pressed(5, 5) -- in the pad, outside the board
    input:released()
    assert.are.equal(1, #log)
  end)
end)
