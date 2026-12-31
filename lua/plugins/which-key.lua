local ui = require("ui.which_key")

return {
  "folke/which-key.nvim",
  lazy = false,
  opts = ui.opts,
  config = function(_, opts) ui.setup(opts) end,
}
