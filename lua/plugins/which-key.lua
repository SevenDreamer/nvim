-- 按空格 Leader 后显示当前可用的快捷键，不重新定义已有键位。
return {
  "folke/which-key.nvim",
  lazy = false,
  opts = {
    preset = "modern",
    triggers = { { "<leader>", mode = "n" } },
    -- 使用有描述的映射，隐藏内部无名快捷键。
    filter = function(mapping)
      return mapping.desc and mapping.desc ~= ""
    end,
    win = {
      border = "rounded",
      width = { min = 28, max = 68 },
      height = { min = 3, max = 18 },
      padding = { 0, 2 },
      col = 0.5,
      row = -1,
      no_overlap = true,
      title = true,
      title_pos = "center",
      wo = { winblend = 0 },
    },
    -- 根据实际窗口宽度自动分列：宽度上限 68，约容纳 3 列；窄屏自动减少。
    layout = { width = { min = 18 }, spacing = 3 },
    icons = { mappings = true, separator = "→", keys = { Space = "󱁐 " } },
    -- 仅设置图标，不改变快捷键已有的动作。
    spec = {
      { "<leader>g", group = "跳转", icon = { icon = "", hl = "Title" } },
      { "<leader>gl", desc = "跳转到行", icon = { icon = "", hl = "Title" } },
      { "<leader>p", group = "面板", icon = { icon = "", hl = "Title" } },
      { "<leader>pl", desc = "左侧边栏", icon = function() return require("config.panels").icon("left") end },
      { "<leader>pr", desc = "右侧边栏", icon = function() return require("config.panels").icon("right") end },
      { "<leader>pd", desc = "底部栏", icon = function() return require("config.panels").icon("bottom") end },
      { "<leader>e", icon = { icon = "", hl = "WhichKeyIconBlue" } },
      { "<leader>w", icon = { icon = "", hl = "WhichKeyIconGreen" } },
      { "<leader>q", icon = { icon = "", hl = "WhichKeyIconRed" } },
    },
    show_help = true,
    show_keys = true,
    plugins = {
      marks = false,
      registers = false,
      spelling = { enabled = false },
      presets = {
        operators = false,
        motions = false,
        text_objects = false,
        windows = false,
        nav = false,
        z = false,
        g = false,
      },
    },
  },
  config = function(_, opts)
    require("which-key").setup(opts)
    -- 边框沿用主题的颜色并使用粗体，确保切换主题时仍然可读。
    local function highlights()
      local float = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false })
      local border = vim.api.nvim_get_hl(0, { name = "FloatBorder", link = false })
      local fg = border.fg
      if not fg or fg == float.bg then fg = vim.o.background == "light" and "#315d99" or "#a5c5ff" end
      vim.api.nvim_set_hl(0, "WhichKeyBorder", { fg = fg, bg = float.bg, bold = true })
      vim.api.nvim_set_hl(0, "WhichKeyTitle", { fg = float.fg or fg, bg = float.bg, bold = true })
    end
    highlights()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("PersonalWhichKeyStyle", { clear = true }),
      callback = highlights,
    })
  end,
}
