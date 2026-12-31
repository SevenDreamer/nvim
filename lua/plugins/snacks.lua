return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  init = function()
    vim.api.nvim_create_user_command("AIWorkspace", function()
      require("ui.workspace.ai_workspace").toggle()
    end, { desc = "AI 工作台界面预览" })
  end,
  opts = {
    picker = {
      enabled = true,
      ui_select = false,
      -- 资源管理器的统一默认值，不影响其他搜索器。
      sources = { explorer = { hidden = true, ignored = true } },
    },
    explorer = { enabled = true, replace_netrw = false },
    dashboard = require("ui.dashboard"),
  },
}
