-- Bakes tile emitters (flags, numbers, mines) into a small light field.
-- Pure Lua, no love.* calls. The tile shader samples the field with linear
-- filtering, so any number of lights costs the same per pixel.
--
-- The field has `res` samples per tile in each direction. Each sample holds
-- the summed color of all emitters in reach: color * strength * (1 - d/reach)^2,
-- clamped to 0..1.
local LightField = {}

-- emitters: list of { x, y, color = {r,g,b}, strength, reach } in board points.
-- Returns { w, h, data } where data[(y * w + x) * 3 + 1 .. 3] is r, g, b (x, y from 0).
function LightField.build(emitters, cols, rows, tileSize, res)
  local w, h = cols * res, rows * res
  local data = {}
  for i = 1, w * h * 3 do data[i] = 0 end
  local texel = tileSize / res

  for _, e in ipairs(emitters) do
    local x0 = math.max(0, math.floor((e.x - e.reach) / texel))
    local x1 = math.min(w - 1, math.ceil((e.x + e.reach) / texel))
    local y0 = math.max(0, math.floor((e.y - e.reach) / texel))
    local y1 = math.min(h - 1, math.ceil((e.y + e.reach) / texel))
    local cr, cg, cb = e.color[1] * e.strength, e.color[2] * e.strength, e.color[3] * e.strength
    for y = y0, y1 do
      local dy = (y + 0.5) * texel - e.y
      for x = x0, x1 do
        local dx = (x + 0.5) * texel - e.x
        local d = math.sqrt(dx * dx + dy * dy)
        if d < e.reach then
          local t = 1 - d / e.reach
          t = t * t
          local k = (y * w + x) * 3
          data[k + 1] = data[k + 1] + cr * t
          data[k + 2] = data[k + 2] + cg * t
          data[k + 3] = data[k + 3] + cb * t
        end
      end
    end
  end

  for i = 1, w * h * 3 do
    if data[i] > 1 then data[i] = 1 end
  end
  return { w = w, h = h, data = data }
end

-- Lists the emitters for a board. `emit` comes from theme.emit.
function LightField.emittersFromBoard(board, emit, tileSize)
  local list = {}
  for row = 1, board.rows do
    for col = 1, board.cols do
      local def
      if board:isFlagged(col, row) then
        def = emit.flag
      elseif board:isBroken(col, row) then
        if board:isMine(col, row) then
          def = board:isExploded(col, row) and emit.exploded or emit.mine
        else
          local n = board:adjacent(col, row)
          if n > 0 then def = { color = emit.numbers[n], strength = emit.number.strength, reachTiles = emit.number.reachTiles } end
        end
      end
      if def then
        list[#list + 1] = {
          x = (col - 0.5) * tileSize, y = (row - 0.5) * tileSize,
          color = def.color, strength = def.strength, reach = def.reachTiles * tileSize,
        }
      end
    end
  end
  return list
end

return LightField
