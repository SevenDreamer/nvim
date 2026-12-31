-- 主题公共初始化：默认回退色及跟随主题更新的当前行行号。
local M = {}

function M.setup()
  -- 插件尚未安装时使用内置备用主题；正式主题由 theme.lua 高优先级加载。
  -- 当前行号跟随界面强调色，切换主题时自动更新。
  local function cursor_number_highlight()
    local function fg(name)
      return vim.api.nvim_get_hl(0, { name = name, link = false }).fg
    end
    local accent = fg("Title") or fg("Identifier") or fg("Normal")
    vim.api.nvim_set_hl(0, "CursorLineNr", { fg = accent, bold = true })
  end
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("PersonalCursorNumberStyle", { clear = true }),
    callback = cursor_number_highlight,
  })
  vim.cmd.colorscheme("habamax")
end

return M
