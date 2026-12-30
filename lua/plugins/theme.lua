-- 固定 Catppuccin Mocha；先加载主题，再加载其他界面插件。
return {
  "catppuccin/nvim",
  name = "catppuccin",
  commit = "605b4603797de970e9f3a4238c199c850da03186",
  lazy = false,
  priority = 1200,
  opts = {
    flavour = "mocha",
    transparent_background = false,
    default_integrations = false,
    integrations = {
      snacks = { enabled = true },
      which_key = true,
      mini = { enabled = true },
    },
  },
  config = function(_, opts)
    require("catppuccin").setup(opts)
    vim.cmd.colorscheme("catppuccin-mocha")
  end,
}
