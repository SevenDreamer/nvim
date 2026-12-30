return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  init = function()
    vim.api.nvim_create_user_command("AIWorkspace", function()
      require("config.ai_ui").toggle()
    end, { desc = "AI 工作台界面预览" })
  end,
  opts = {
    picker = { enabled = true, ui_select = false },
    explorer = { enabled = true, replace_netrw = false },
    dashboard = {
      enabled = true,
      preset = {
        header = "N E O V I M",
        keys = {
          { icon = " ", key = "n", desc = "新建文件", action = ":enew" },
          { icon = " ", key = "e", desc = "浏览文件", action = ":edit ." },
          { icon = " ", key = "r", desc = "最近文件", action = ":browse oldfiles" },
          { icon = " ", key = "c", desc = "编辑配置", action = ":edit $MYVIMRC" },
          { icon = "󰒲 ", key = "l", desc = "插件管理", action = ":Lazy" },
          { icon = " ", key = "q", desc = "退出", action = ":qa" },
        },
      },
      sections = {
        function(dashboard)
          local size = dashboard:size()
          local w, h = size.width, size.height
          local pokemon = require("config.pokemon")
          local art, aw, ah = pokemon.section()
          local pane_gap = 4
          local menu_min = 32
          local function can_split()
            return w >= 92 and aw and (math.max(menu_min, aw + 2) * 2 + pane_gap <= w)
              and ah + 2 <= h
          end

          local split = can_split()
          local single_width = math.max(1, math.min(60, w - 2))
          -- 小窗口优先保证菜单可用，并切换到更小的图案。
          if not split and (not aw or aw > single_width or ah + 10 > h) then
            art, aw, ah = pokemon.section(true)
            split = can_split()
          end
          local show_art = aw and (split or (aw <= single_width and ah + 10 <= h))
          dashboard.opts.pane_gap = pane_gap
          dashboard.opts.width = split
            and math.min(math.max(60, aw + 2), math.floor((w - pane_gap) / 2))
            or single_width

          local stats = require("lazy.stats").stats()
          local ms = math.floor(stats.startuptime * 100 + 0.5) / 100
          local footer = {
            align = "center",
            text = dashboard.opts.width >= 44 and {
              { "已加载 ", hl = "footer" },
              { stats.loaded .. "/" .. stats.count, hl = "special" },
              { " 个插件 · 耗时 ", hl = "footer" },
              { ms .. " 毫秒", hl = "special" },
            } or { { stats.loaded .. "/" .. stats.count .. " 个插件", hl = "footer" } },
          }

          local items = {}
          if h >= 10 then table.insert(items, { section = "header" }) end
          if show_art and not split then
            art.pane = 1
            table.insert(items, art)
          end
          table.insert(items, {
            section = "keys",
            gap = split and h >= 20 and 1 or 0,
            padding = split and h >= 20 and 1 or 0,
          })
          if h >= 9 then table.insert(items, footer) end
          if show_art and split then table.insert(items, art) end
          return items
        end,
      },
    },
  },
}
