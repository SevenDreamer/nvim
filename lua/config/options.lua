-- 编辑器选项与原生搜索。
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
