-- 全局 Leader 与常用快捷键，需在插件加载前设置。
vim.g.mapleader = " "
vim.g.maplocalleader = ","

vim.keymap.set("n", "<leader>e", "<cmd>edit .<cr>", { desc = "浏览当前目录" })
vim.keymap.set("n", "<leader>w", "<cmd>write<cr>", { desc = "保存文件" })
vim.keymap.set("n", "<leader>q", "<cmd>quit<cr>", { desc = "退出窗口" })
