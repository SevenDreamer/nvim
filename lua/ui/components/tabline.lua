-- 左侧资源管理器在全局 Tabline 中占据与真实侧栏一致的宽度。
local M = {}
local api = vim.api

function M.offset()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].personal_panel_side == "left" and api.nvim_win_get_config(win).relative == "" then
      local pos = api.nvim_win_get_position(win)
      -- 真实分屏右侧还有一个分隔符单元格。
      return pos[2] + api.nvim_win_get_width(win) + 1
    end
  end
  return 0
end

function M.file_width()
  local columns = vim.o.columns
  local right = math.max(14, math.floor(columns * 0.18) + 9)
  return math.max(8, math.min(math.floor(columns * 0.65), columns - M.offset() - right))
end

function M.component()
  return {
    function()
      local width = M.offset()
      if width == 0 then return "" end
      local title = width >= 13 and "  资源管理器" or (width >= 6 and " 文件" or "")
      return title .. string.rep(" ", math.max(0, width - vim.fn.strdisplaywidth(title)))
    end,
    separator = "",
    padding = 0,
    color = function()
      local function hl(name) return api.nvim_get_hl(0, { name = name, link = false }) end
      local fg = hl("Title").fg or hl("Normal").fg
      local bg = hl("SnacksPickerList").bg or hl("NormalFloat").bg or hl("Normal").bg
      return { fg = fg and string.format("#%06x", fg) or "None",
        bg = bg and string.format("#%06x", bg) or "None", gui = "bold" }
    end,
  }
end

return M