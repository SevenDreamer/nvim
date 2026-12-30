-- 编辑器选项、原生搜索与默认配色。
vim.opt.number = true
vim.opt.relativenumber = true
-- 只高亮光标所在行的行号，不给整行添加背景色。
vim.opt.cursorline = true
vim.opt.cursorlineopt = "number"
vim.opt.termguicolors = true
vim.opt.ruler = false -- 底部位置由 Lualine 显示，避免命令行重复。
vim.opt.showmode = false -- 模式已在全局状态栏显示。
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.clipboard = "unnamedplus"

-- 原生目录浏览与项目搜索。
if vim.fn.executable("rg") == 1 then
  vim.opt.grepprg = "rg --vimgrep --smart-case"
  vim.opt.grepformat = "%f:%l:%c:%m"
end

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
