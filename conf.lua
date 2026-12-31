function love.conf(t)
  t.identity = "minesweeper"
  t.version = "11.5"
  t.window.title = "Minesweeper"
  t.window.width = 390
  t.window.height = 844
  t.window.resizable = true
  t.window.highdpi = true
  t.window.msaa = 4
  -- No audio yet. Disabling it avoids OpenAL/PipeWire errors in containers.
  t.modules.audio = false
  t.modules.sound = false
end
