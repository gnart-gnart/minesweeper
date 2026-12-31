-- Maps the fixed logical screen to the window. Letterboxed and centered.
-- Nothing else should touch raw window coordinates.
local config = require("src.config")

local viewport = { scale = 1, ox = 0, oy = 0 }

function viewport.resize(w, h)
  local s = math.min(w / config.logicalW, h / config.logicalH)
  viewport.scale = s
  viewport.ox = (w - config.logicalW * s) / 2
  viewport.oy = (h - config.logicalH * s) / 2
end

function viewport.toLogical(x, y)
  return (x - viewport.ox) / viewport.scale, (y - viewport.oy) / viewport.scale
end

-- Window-space delta to logical delta.
function viewport.deltaToLogical(dx, dy)
  return dx / viewport.scale, dy / viewport.scale
end

-- Call before drawing logical content; pair with viewport.detach().
function viewport.attach()
  love.graphics.push()
  love.graphics.translate(viewport.ox, viewport.oy)
  love.graphics.scale(viewport.scale)
  love.graphics.setScissor(viewport.ox, viewport.oy,
    config.logicalW * viewport.scale, config.logicalH * viewport.scale)
end

function viewport.detach()
  love.graphics.setScissor()
  love.graphics.pop()
end

return viewport
