-- 按空格 Leader 后显示当前可用的快捷键，不重新定义已有键位。
return {
  "folke/which-key.nvim",
  lazy = false,
  opts = {
    preset = "modern",
    delay = 200,
    triggers = { { "<leader>", mode = "n" } },
    icons = { mappings = false, keys = { Space = "空格 " } },
    show_help = false,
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
}