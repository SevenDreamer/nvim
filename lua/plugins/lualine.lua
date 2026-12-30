-- 精简状态栏：只显示日常编辑需要的信息，首页不显示状态栏。
-- 模式名称使用英文首字母大写，如 Normal、Insert、Visual、V-Line。
local function mode_title(mode)
  return (mode:lower():gsub("(%a)(%a*)", function(first, rest)
    return first:upper() .. rest
  end))
end

return {
  "nvim-lualine/lualine.nvim",
  lazy = false,
  opts = {
    options = {
      icons_enabled = true,
      theme = "auto",
      component_separators = { left = "|", right = "|" },
      section_separators = { left = "", right = "" },
      disabled_filetypes = { statusline = { "snacks_dashboard", "personal_panel_preview" }, winbar = {} },
      globalstatus = false,
    },
    -- 顶部 Tabline 预览：左侧文件缓冲区，右侧 Vim 标签页。
    tabline = {
      lualine_a = { { "buffers", mode = 0, show_filename_only = true,
        show_modified_status = true, max_length = function() return math.floor(vim.o.columns * 0.65) end,
        filetype_names = { snacks_dashboard = "首页" },
        symbols = { modified = " ●", alternate_file = "", directory = "" } } },
      lualine_y = { { "tabs", mode = 0, max_length = function() return math.floor(vim.o.columns * 0.18) end } },
      lualine_z = { require("config.panels").component("left"), require("config.panels").component("bottom"), require("config.panels").component("right") },
    },
    sections = {
      lualine_a = { { "mode", fmt = mode_title } },
      lualine_b = { "branch" },
      lualine_c = { { "filename", path = 1, symbols = { modified = "[已修改]", readonly = "[只读]", unnamed = "[无文件名]", newfile = "[新文件]" } } },
      lualine_x = { "filetype" },
      lualine_y = { "progress" },
      lualine_z = { "location" },
    },
    inactive_sections = {
      lualine_a = {}, lualine_b = {}, lualine_c = { "filename" },
      lualine_x = { "location" }, lualine_y = {}, lualine_z = {},
    },
  },
}