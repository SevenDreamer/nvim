-- 验证浮窗布局、输入预览、焦点恢复与窄屏模式。
local api = vim.api
local ui = require("ui.workspace.ai_workspace")
local function main()
  local original_win = api.nvim_get_current_win()
  local original_buf = api.nvim_get_current_buf()
  local original_lines = api.nvim_buf_get_lines(original_buf, 0, -1, false)
  assert(vim.fn.exists(":AIWorkspace") == 2, "缺少预览入口")
  vim.o.columns, vim.o.lines = 120, 40
  local state = assert(ui.open())
  assert(vim.tbl_count(state.wins) == 4, "宽屏应显示四区")
  for name, w in pairs(state.wins) do
    assert(w:valid() and api.nvim_win_get_config(w.win).relative ~= "", "区域不是浮窗：" .. name)
    assert(vim.wo[w.win].winhighlight:find("FloatBorder:AIWorkspaceBorder", 1, true), "边框未绑定独立高亮")
    local border = api.nvim_get_hl(0, { name = "AIWorkspaceBorder", link = false })
    assert(border.fg and border.fg ~= border.bg and border.bold, "边框应可见且使用粗体")
    assert(#api.nvim_win_get_config(w.win).border == 8, "浮窗缺少完整四边边框")
    assert(vim.bo[w.buf].buftype == "nofile", "不得使用项目文件缓冲区")
  end
  assert(api.nvim_win_get_height(state.wins.prompt.win) == 2, "输入区域应保持紧凑")
  assert(api.nvim_get_current_win() == state.wins.prompt.win, "默认焦点未进入输入区")
  assert(not vim.bo[state.wins.chat.buf].modifiable and vim.bo[state.wins.prompt.buf].modifiable)
  api.nvim_feedkeys(vim.keycode("<Tab>"), "mx", false)
  assert(api.nvim_get_current_win() == state.wins.settings.win, "Tab 未切换到模型设置")
  api.nvim_feedkeys(vim.keycode("<S-Tab>"), "mx", false)
  assert(api.nvim_get_current_win() == state.wins.prompt.win, "Shift-Tab 未返回输入区")
  api.nvim_buf_set_lines(state.wins.prompt.buf, 0, -1, false, { "测试：只作界面预览" })
  api.nvim_feedkeys(vim.keycode("<CR>"), "mx", false)
  assert(vim.wait(1500, function()
    return table.concat(api.nvim_buf_get_lines(state.wins.chat.buf, 0, -1, false), "\n"):find("测试：只作界面预览", 1, true)
  end), "输入未进入本地对话")
  assert(api.nvim_buf_get_lines(state.wins.prompt.buf, 0, -1, false)[1] == "")
  vim.o.columns, vim.o.lines = 80, 24
  state.layout:update()
  for _, w in pairs(state.wins) do
    assert(w:valid() and api.nvim_win_get_width(w.win) > 0 and api.nvim_win_get_height(w.win) > 0, "缩放后窗口不有效")
  end
  vim.cmd("AIWorkspace")
  assert(vim.wait(1500, function() return api.nvim_get_current_win() == original_win end), "未恢复原窗口")
  assert(state.layout.closed)
  assert(vim.deep_equal(original_lines, api.nvim_buf_get_lines(original_buf, 0, -1, false)), "原文件内容变化")
  vim.o.columns, vim.o.lines = 55, 20
  local compact = assert(ui.open())
  assert(vim.tbl_count(compact.wins) == 2, "窄屏应只显示对话和输入")
  vim.cmd("AIWorkspace")
  assert(vim.wait(1500, function() return api.nvim_get_current_win() == original_win end))
  print("AI 工作台：四区浮窗、两区紧凑布局、本地输入、缩放、关闭与焦点恢复通过")
end
local ok, err = xpcall(main, debug.traceback)
if not ok then print(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
