-- 统一文件、目录和其他图标；兼容使用 nvim-web-devicons 接口的插件。
return {
  "nvim-mini/mini.icons",
  lazy = false,
  priority = 900,
  opts = { style = "glyph" },
  config = function(_, opts)
    local icons = require("mini.icons")
    icons.setup(opts)
    icons.mock_nvim_web_devicons()
  end,
}