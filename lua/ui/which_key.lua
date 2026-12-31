-- Which-key 界面、分组、图标及实时缩放。
return {
  opts = {
    preset = "modern",
    triggers = { { "<leader>", mode = "n" } },
    -- 使用有描述的映射，隐藏内部无名快捷键。
    filter = function(mapping)
      return mapping.desc and mapping.desc ~= ""
    end,
    win = {
      border = "rounded",
      width = { min = 28, max = 84 },
      height = { min = 3, max = 18 },
      padding = { 0, 2 },
      col = 0.5,
      row = -1,
      no_overlap = true,
      title = true,
      title_pos = "center",
      wo = { winblend = 0 },
    },
    -- 预留中文长标签和图标的宽度，宽屏最多三列，窄屏自动减少。
    layout = { width = { min = 18 }, spacing = 3 },
    sort = { "local", "order", "group", "alphanum", "mod" },
    icons = { mappings = true, separator = "→", keys = { Space = "󱁐 " } },
    -- 仅设置图标，不改变快捷键已有的动作。
    spec = {
      { "<leader>g", group = "跳转", icon = { icon = "", hl = "Title" } },
      { "<leader>gl", desc = "跳转到行", icon = { icon = "", hl = "Title" } },
      { "<leader>p", group = "面板", icon = { icon = "", hl = "Title" } },
      { "<leader>pl", desc = "左侧边栏", icon = function() return require("ui.workspace.panels").icon("left") end },
      { "<leader>pr", desc = "右侧边栏", icon = function() return require("ui.workspace.panels").icon("right") end },
      { "<leader>pd", desc = "底部栏", icon = function() return require("ui.workspace.panels").icon("bottom") end },
      -- real 仅为真实存在的局部映射提供图标，不在编辑区新增键位。
      { "<leader>H", real = true, desc = "切换隐藏文件", icon = function() return require("ui.workspace.explorer").filter_icon("hidden") end },
      { "<leader>I", real = true, desc = "切换忽略文件", icon = function() return require("ui.workspace.explorer").filter_icon("ignored") end },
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
  setup = function(opts)
    -- 以可用字符宽度限制最多三列；保留窄窗口的紧凑布局。
    local function column_min()
      local width = math.min(vim.o.columns, 84)
      return math.max(18, math.floor(width / 3) - 3)
    end
    opts.layout.width.min = column_min()
    require("which-key").setup(opts)
    vim.api.nvim_create_autocmd("VimResized", {
      group = vim.api.nvim_create_augroup("PersonalWhichKeyResize", { clear = true }),
      callback = function()
        require("which-key.config").layout.width.min = column_min()
        -- 锁定版 Which-key 不监听缩放，已打开时直接重绘其现有视图，不重启按键等待。
        local view = require("which-key.view")
        if view.valid() then vim.schedule(function() if view.valid() then view.show() end end) end
      end,
    })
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
