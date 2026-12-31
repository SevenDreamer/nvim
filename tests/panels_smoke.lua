-- 验证面板布局、顶部真实点击回调，以及 Which-key 分组和实际按键。
local a = vim.api
local lualine = require("lualine")
local panels = require("ui.workspace.panels")
local sides = { "left", "bottom", "right" }
local keys = { left = "l", bottom = "d", right = "r" }
local orders = { {1,2,3}, {1,3,2}, {2,1,3}, {2,3,1}, {3,1,2}, {3,2,1} }
local function guarded(fn)
  return function()
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print(err); vim.cmd("cquit 1") end
  end
end
local function click(i)
  lualine.get_config().tabline.lualine_z[i].on_click(1, "l", "")
end
local function colors(open)
  lualine.refresh({ place = {"tabline"}, force = true })
  local fill = a.nvim_get_hl(0, {name="lualine_c_normal", link=false}).bg
  local fg = a.nvim_get_hl(0, {name=open and "Title" or "Comment", link=false}).fg
  local count = 0
  for group in vim.o.tabline:gmatch("%%#(lualine_z_%d+[^#]*)#") do
    local h = a.nvim_get_hl(0, {name=group, link=false})
    assert(h.bg == fill and h.fg == fg, "图标底色或主题强调色不符")
    count = count + 1
  end
  assert(count == 3, "顶部应有三个图标")
end
local function menu_has(...)
  local labels = {...}
  for _, win in ipairs(a.nvim_list_wins()) do
    if a.nvim_win_get_config(win).relative ~= "" then
      local text = table.concat(a.nvim_buf_get_lines(a.nvim_win_get_buf(win), 0, -1, false), "\n")
      local found = true
      for _, label in ipairs(labels) do found = found and text:find(label, 1, true) ~= nil end
      if found then return true end
    end
  end
  return false
end
vim.defer_fn(guarded(function()
  vim.o.columns, vim.o.lines = 120, 40
  local editor = a.nvim_get_current_win()
  colors(false)
  for _, order in ipairs(orders) do
    for _, i in ipairs(order) do click(i); assert(panels.is_open(sides[i])) end
    local layout = vim.fn.winlayout()
    assert(layout[1] == "row" and #layout[2] == 3 and layout[2][2][1] == "col", "面板布局不正确")
    colors(true)
    for j = 3, 1, -1 do local i = order[j]; click(i); assert(not panels.is_open(sides[i])) end
    colors(false)
    assert(#a.nvim_tabpage_list_wins(0) == 1 and a.nvim_get_current_win() == editor, "编辑窗口未恢复")
  end
  print("六种布局顺序及主题色通过")
  -- 在不同窗口宽度下，面板开启/关闭不应使剩余侧栏或底栏变宽/变高。
  local function dimensions()
    local result = {}
    for _, win in ipairs(a.nvim_tabpage_list_wins(0)) do
      local side = vim.w[win].personal_panel_side
      if side then result[side] = side == "bottom" and a.nvim_win_get_height(win) or a.nvim_win_get_width(win) end
    end
    return result
  end
  for _, columns in ipairs({120, 60, 45}) do
    vim.o.columns = columns
    for _, order in ipairs(orders) do
      for _, i in ipairs(order) do
        local before = dimensions()
        click(i)
        local after = dimensions()
        for side, size in pairs(before) do
          assert(after[side] == size, "开启其他面板时尺寸改变：" .. side)
        end
      end
      for _, i in ipairs(order) do
        local before = dimensions()
        click(i)
        for side, size in pairs(dimensions()) do
          assert(before[side] == size, "关闭其他面板时尺寸改变：" .. side)
        end
      end
      assert(#a.nvim_tabpage_list_wins(0) == 1 and a.nvim_get_current_win() == editor)
    end
  end
  vim.o.columns = 120
  click(1); click(3)
  local right
  for _, win in ipairs(a.nvim_tabpage_list_wins(0)) do
    if vim.w[win].personal_panel_side == "right" then right = win end
  end
  a.nvim_win_set_width(assert(right), 32)
  click(1)
  assert(a.nvim_win_get_width(right) == 32, "手动调整后的侧栏宽度未保留")
  click(3)
  print("宽/中/窄屏面板尺寸与手动调整宽度通过")
  local function check_key(i)
    if i > #sides then
      assert(#a.nvim_tabpage_list_wins(0) == 1 and a.nvim_get_current_win() == editor)
      print("Which-key 面板分组、实际快捷键与点击同步通过")
      vim.cmd("qa!"); return
    end
    local side = sides[i]
    a.nvim_input(" p")
    vim.defer_fn(guarded(function()
      assert(menu_has("左侧边栏", "右侧边栏", "底部栏", "", "", ""), "面板子菜单或关闭图标未显示")
      a.nvim_input(keys[side])
      vim.defer_fn(guarded(function()
        assert(panels.is_open(side), "快捷键未开启面板：" .. side)
        click(i)
        assert(not panels.is_open(side), "点击与按键状态不同步")
        click(i)
        a.nvim_input(" p")
        vim.defer_fn(guarded(function()
          assert(menu_has(panels.icon(side).icon), "已开启面板图标未同步到快捷键菜单")
          a.nvim_input(keys[side])
          vim.defer_fn(guarded(function()
            assert(not panels.is_open(side), "快捷键未关闭面板：" .. side)
            check_key(i + 1)
          end), 500)
        end), 900)
      end), 300)
    end), 900)
  end
  check_key(1)
end), 500)
