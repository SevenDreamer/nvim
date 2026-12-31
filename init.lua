-- 精简 Neovim 配置入口：先加载基础选项与键位，再启动插件管理。
require("config.options")
require("config.keymaps")
require("ui.theme").setup()
require("config.lazy")
