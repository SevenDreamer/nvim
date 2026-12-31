-- 全局 Leader 与常用快捷键，需在插件加载前设置。
vim.g.mapleader = " "
vim.g.maplocalleader = ","

-- 暂不使用宏录制，并阻止将 :q 误输入为 q: 时打开命令历史窗口。
-- 面板、首页等缓冲区自己的 q 映射不受影响。
vim.keymap.set("n", "q:", "<Nop>", { silent = true })
vim.keymap.set("n", "q", "<Nop>", { silent = true })

vim.keymap.set("n", "<leader>e", function() require("ui.workspace.panels").focus_explorer() end, { desc = "资源管理器" })
vim.keymap.set("n", "<leader>w", "<cmd>write<cr>", { desc = "保存文件" })
vim.keymap.set("n", "<leader>q", "<cmd>quit<cr>", { desc = "退出窗口" })

-- 面板快捷键与顶部图标使用相同的开关逻辑。
vim.keymap.set("n", "<leader>pl", function() require("ui.workspace.panels").toggle("left") end, { desc = "左侧边栏" })
vim.keymap.set("n", "<leader>pr", function() require("ui.workspace.panels").toggle("right") end, { desc = "右侧边栏" })
vim.keymap.set("n", "<leader>pd", function() require("ui.workspace.panels").toggle("bottom") end, { desc = "底部栏" })

vim.keymap.set("n", "<leader>gl", function() require("ui.pickers.goto_line").open() end, { desc = "跳转到行" })
