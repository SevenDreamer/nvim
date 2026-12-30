-- 精简 Neovim 配置：先保留原生编辑体验，再逐步添加插件。
vim.g.mapleader = " "
vim.g.maplocalleader = ","

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.termguicolors = true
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

vim.keymap.set("n", "<leader>e", "<cmd>edit .<cr>", { desc = "浏览当前目录" })
vim.keymap.set("n", "<leader>w", "<cmd>write<cr>", { desc = "保存文件" })
vim.keymap.set("n", "<leader>q", "<cmd>quit<cr>", { desc = "退出窗口" })

vim.cmd.colorscheme("habamax")

-- 插件管理。
require("config.lazy")
