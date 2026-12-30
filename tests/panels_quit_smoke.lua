-- 使用真实的 :q / :q! 验证最后普通编辑器退出、分屏、标签页和未保存保护。
local a = vim.api
local p = require("config.panels")
local function run()
  vim.o.columns, vim.o.lines = 120, 40
  local function open_all()
    for _, side in ipairs({"left", "right", "bottom"}) do
      if not p.is_open(side) then p.toggle(side) end
      assert(p.is_open(side))
    end
  end
  local function all_open()
    return p.is_open("left") and p.is_open("right") and p.is_open("bottom")
  end
  local editor = a.nvim_get_current_win()
  open_all()
  -- 从侧栏执行 :q 只关闭侧栏，不关闭编辑器。
  for _, w in ipairs(a.nvim_tabpage_list_wins(0)) do
    if vim.w[w].personal_panel_side == "left" then a.nvim_set_current_win(w); break end
  end
  vim.cmd.quit()
  assert(not p.is_open("left") and a.nvim_win_is_valid(editor) and p.is_open("right"))
  a.nvim_set_current_win(editor)
  open_all()
  -- 有其他普通编辑器时，只关闭当前分屏，保留面板。
  vim.cmd.vsplit()
  vim.cmd.quit()
  assert(a.nvim_win_is_valid(editor) and all_open(), "关闭普通分屏时误关面板")
  -- 另一标签页的面板与原标签页独立，退出最后编辑窗只关闭该标签页。
  local tab = a.nvim_get_current_tabpage()
  vim.cmd.tabnew()
  open_all()
  vim.cmd.quit()
  assert(a.nvim_get_current_tabpage() == tab and a.nvim_win_is_valid(editor) and all_open(), "跨标签退出异常")
  -- 未保存时 :q 应报 E37，且恢复原来的面板，不写入用户文件。
  local buf = a.nvim_get_current_buf()
  a.nvim_buf_set_lines(buf, 0, 0, false, {"unsaved test"})
  local ok, err = pcall(vim.cmd.quit)
  assert(not ok and tostring(err):find("E37", 1, true) and vim.bo[buf].modified, "未保存保护失败")
  assert(vim.wait(1500, all_open, 10), "退出被拒后未恢复面板")
  print("面板内退出、普通分屏、标签页和未保存保护通过")
  if vim.g.panels_quit_force ~= 1 then vim.bo[buf].modified = false end
  -- 退出若只关闭编辑器，这行会继续执行并报告失败。
  vim.cmd(vim.g.panels_quit_force == 1 and "q!" or "q")
  error("最后普通编辑窗口退出后仍留在 Neovim")
end
vim.defer_fn(function()
  local ok, err = xpcall(run, debug.traceback)
  if not ok then print(err); vim.cmd("cquit 1") end
end, 500)
