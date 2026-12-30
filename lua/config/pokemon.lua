-- Render the colorscript's ANSI truecolor output as native dashboard highlights.
-- This avoids Windows ConPTY output capture issues.
local M = {}
local sprites = {}

function M.section(compact)
  local exe = vim.fn.stdpath("data") .. "/tools/pokemon-go-colorscripts-v0.3.1/pokemon-go-colorscripts.exe"
  if vim.fn.executable(exe) ~= 1 then
    exe = vim.fn.exepath("pokemon-go-colorscripts")
    if exe == "" then return {} end
  end
  local key = compact and "compact" or "full"
  local sprite = sprites[key]
  if not sprite then
    local ok, result = pcall(function()
      local names = { "pikachu", "bulbasaur", "charmander", "squirtle" }
      local cmd = compact and { exe, "-n", names[math.random(#names)], "--no-title" }
        or { exe, "-r", "--no-title" }
      return vim.system(cmd, { text = true, timeout = 2000 }):wait()
    end)
    if not ok or result.code ~= 0 or not result.stdout then return {} end
    local raw = result.stdout:gsub("\r", ""):gsub("\n$", "")
    local spans, pos, fg, bg = {}, 1, nil, nil
    local function append(s)
      if s == "" then return end
      local hl
      if fg or bg then
        hl = "Pokemon_" .. (fg or "none"):gsub("#", "") .. "_" .. (bg or "none"):gsub("#", "")
        vim.api.nvim_set_hl(0, hl, { fg = fg, bg = bg })
      end
      table.insert(spans, { s, hl = hl })
    end
    while true do
      local a, b, sgr = raw:find("\27%[([0-9;]*)m", pos)
      if not a then append(raw:sub(pos)); break end
      append(raw:sub(pos, a - 1))
      local mode, r, g, blue = sgr:match("^(%d+);2;(%d+);(%d+);(%d+)$")
      if sgr == "0" or sgr == "" then fg, bg = nil, nil
      elseif mode then
        local hex = string.format("#%02x%02x%02x", tonumber(r), tonumber(g), tonumber(blue))
        if mode == "38" then fg = hex elseif mode == "48" then bg = hex end
      end
      pos = b + 1
    end
    local rows = vim.split(raw:gsub("\27%[[0-9;]*m", ""), "\n", { plain = true })
    local width = 0
    for _, line in ipairs(rows) do width = math.max(width, vim.api.nvim_strwidth(line)) end
    sprite = { spans = spans, width = width, height = #rows }
    sprites[key] = sprite
  end
  return { pane = 2, align = "center", text = vim.deepcopy(sprite.spans) }, sprite.width, sprite.height
end

return M