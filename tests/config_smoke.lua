-- 在完整配置启动后检查插件锁定、自动安装、中文首页和动态布局。
local function main()
  assert(vim.v.errmsg == "", "启动错误：" .. vim.v.errmsg)
  assert(package.loaded["config.options"] and package.loaded["config.keymaps"], "基础配置模块未加载")
  assert(vim.g.mapleader == " " and vim.g.maplocalleader == ",", "Leader 键改变")
  assert(vim.o.number and vim.o.relativenumber and vim.o.termguicolors)
  assert(vim.o.ignorecase and vim.o.smartcase and vim.o.splitright and vim.o.splitbelow)
  assert(vim.o.expandtab and vim.o.shiftwidth == 4 and vim.o.tabstop == 4)
  assert(vim.o.clipboard == "unnamedplus" and vim.g.colors_name == "catppuccin-mocha")
  local palette = require("catppuccin.palettes").get_palette("mocha")
  assert(vim.api.nvim_get_hl(0, {name = "Normal", link = false}).bg == tonumber(palette.base:sub(2), 16), "主题背景不符")
  local border = vim.api.nvim_get_hl(0, {name = "FloatBorder", link = false})
  assert(border.fg and border.fg ~= border.bg, "主题浮窗边框不可见")
  assert(vim.fn.maparg("<Space>e", "n", false, true).desc == "资源管理器")
  for lhs, rhs in pairs({ ["<Space>w"] = "<cmd>write<cr>", ["<Space>q"] = "<cmd>quit<cr>" }) do
    assert(vim.fn.maparg(lhs, "n"):lower() == rhs, "快捷键改变：" .. lhs)
  end
  local config = require("lazy.core.config")
  local lockpath = vim.env.NVIM_CI_LOCKFILE or vim.fn.stdpath("config") .. "/lazy-lock.json"
  local lock = vim.json.decode(table.concat(vim.fn.readfile(lockpath), "\n"))
  local count = 0
  for name, plugin in pairs(config.plugins) do
    count = count + 1
    local expected = assert(lock[name], "未锁定的插件：" .. name)
    local head = vim.system({ "git", "-C", plugin.dir, "rev-parse", "HEAD" }, { text = true }):wait()
    assert(head.code == 0 and vim.trim(head.stdout) == expected.commit, "插件版本不匹配：" .. name)
  end
  assert(count == vim.tbl_count(lock), "插件数量与锁文件不一致")
  assert(Snacks.config.dashboard.enabled, "未开启首页")
  assert(Snacks.config.picker.enabled, "未开启快速搜索")
  assert(Snacks.config.explorer.enabled and not Snacks.config.explorer.replace_netrw, "资源管理器应开启但不替换原生目录浏览")
  for _, key in ipairs({ "indent", "notifier", "terminal", "scroll", "input" }) do
    assert(not Snacks.config[key].enabled, "额外模块被开启：" .. key)
  end

  local installer = require("tools.pokemon_install")
  local expected_tool = installer.path(vim.fn.stdpath("data") .. "/tools")
  if vim.env.NVIM_CI_FRESH == "1" then
    assert(expected_tool and vim.fn.executable(expected_tool) == 0, "验证必须使用全新数据目录")
    assert(vim.fn.exepath("pokemon-go-colorscripts") == "", "不应依赖预装宝可梦工具")
  end
  local updated, failure = false, nil
  local original_notify = vim.notify
  vim.notify = function(message, level, opts)
    if level == vim.log.levels.WARN and message:find("宝可梦工具", 1, true) then failure = message end
    original_notify(message, level, opts)
  end
  vim.api.nvim_create_autocmd("User", {
    pattern = "SnacksDashboardUpdate",
    callback = function() updated = true end,
  })

  vim.o.columns, vim.o.lines = 150, 45
  local dashboard = Snacks.dashboard.open({ win = 0, buf = 0 })
  local function contents()
    return table.concat(vim.api.nvim_buf_get_lines(dashboard.buf, 0, -1, false), "\n")
  end
  local function has_art()
    local text = contents()
    return text:find("▀", 1, true) or text:find("▄", 1, true)
  end
  assert(contents():find("插件管理", 1, true), "无图案时中文首页应正常")
  assert(vim.wait(430000, function() return has_art() ~= nil or failure ~= nil end, 100), "首页图案加载超时")
  vim.notify = original_notify
  assert(has_art(), failure or "未显示宝可梦图案")
  if vim.env.NVIM_CI_FRESH == "1" then
    assert(updated and vim.fn.executable(expected_tool) == 1, "首次后台安装未触发首页刷新")
  end

  local marks = vim.api.nvim_buf_get_extmarks(dashboard.buf, -1, 0, -1, { details = true })
  local colored = 0
  for _, mark in ipairs(marks) do
    if type(mark[4].hl_group) == "string" and mark[4].hl_group:match("^Pokemon_") then colored = colored + 1 end
  end
  assert(colored > 0, "没有像素颜色高亮")
  for _, size in ipairs({{150,45},{110,30},{80,35},{55,24},{45,14},{30,12},{25,10},{150,45}}) do
    vim.o.columns, vim.o.lines = size[1], size[2]
    dashboard:update()
    local lines = vim.api.nvim_buf_get_lines(dashboard.buf, 0, -1, false)
    local win = dashboard:size()
    local max_width = 0
    for _, line in ipairs(lines) do max_width = math.max(max_width, vim.api.nvim_strwidth(line)) end
    assert(contents():find("插件管理", 1, true), "中文菜单丢失")
    for _, icon in ipairs({ "", "", "", "", "󰒲", "" }) do
      assert(contents():find(icon, 1, true), "首页菜单图标丢失：" .. icon)
    end
    assert(max_width <= win.width and #lines <= win.height, "首页溢出：" .. size[1] .. "x" .. size[2])
    if size[1] == 150 then assert(#dashboard.panes == 2 and has_art(), "宽屏双栏失败") end
    if size[1] == 80 then assert(#dashboard.panes == 1 and has_art(), "窄屏单栏失败") end
    if size[1] == 45 then assert(#dashboard.panes == 1 and not has_art(), "紧凑布局失败") end
    print("布局通过：" .. size[1] .. "x" .. size[2])
  end
  -- 首页 e 与普通模式 Space e 统一进入真实文件树。
  assert(contents():find("资源管理器", 1, true), "首页资源管理器入口未显示")
  vim.api.nvim_feedkeys("e", "mx", false)
  assert(vim.wait(2000, function()
    local picker = require("ui.workspace.explorer").current()
    return picker and picker.list.win:valid() and vim.api.nvim_get_current_win() == picker.list.win.win
  end, 20), "首页 e 未打开并聚焦资源管理器")
  require("ui.workspace.explorer").close()
  print("配置启动、锁定插件、自动图案安装、颜色、动态布局及首页入口均通过")
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
  print(err)
  vim.cmd("cquit 1")
else
  vim.cmd("qa!")
end