-- 使用 AgentSDK 脚本适配器离线验证真实会话接口、流式显示、权限和布局。
local api = vim.api
local ui = require("ui.workspace.ai_workspace")
local function main()
  local original_win = api.nvim_get_current_win()
  local original_buf = api.nvim_get_current_buf()
  local original_lines = api.nvim_buf_get_lines(original_buf, 0, -1, false)
  assert(vim.fn.exists(":AIWorkspace") == 2, "缺少预览入口")
  vim.o.columns, vim.o.lines = 120, 40
  local scripted = require("agentsdk.test").adapter({
    type = "acp",
    replies = {
      {
        { type = "text", text = "第一段" },
        { type = "text", text = "\n第二段" },
        { type = "done" },
      },
      { { type = "error", message = "离线测试错误" } },
      {
        {
          type = "permission_request",
          tool_call = { id = "1", kind = "execute", title = "测试执行权限" },
          options = {
            { id = "allow", name = "允许", kind = "allow_once" },
            { id = "reject", name = "拒绝", kind = "reject_once" },
          },
        },
        { type = "text", text = "已拒绝升级" },
        { type = "done" },
      },
    },
  })
  require("agentsdk").setup({ adapters = { scripted = scripted } })
  local sdk = require("agentsdk").use({ plugin = "nvim-smoke", version = "0.2" })
  local adapter = assert(sdk.adapter("scripted"))
  local state = assert(ui.open({ adapter = adapter }))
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
  local function chat_text()
    return table.concat(api.nvim_buf_get_lines(state.wins.chat.buf, 0, -1, false), "\n")
  end
  local function send(prompt)
    api.nvim_buf_set_lines(state.wins.prompt.buf, 0, -1, false, { prompt })
    api.nvim_feedkeys(vim.keycode("<CR>"), "mx", false)
    assert(vim.wait(2500, function() return not state.busy end, 20), "离线会话超时")
  end
  assert(not state.session, "打开窗口不应自动发出模型请求")
  send("测试流式回复")
  assert(state.status == "已连接" and chat_text():find("第一段\n第二段", 1, true), "流式回复未正确拼接")
  assert(#scripted.requests == 1 and scripted.requests[1].content[1].text == "测试流式回复", "未发送原始用户消息")
  assert(scripted.requests[1].mode == "read-only", "未启用只读模式")
  assert(vim.tbl_isempty(scripted.requests[1].tools or {}), "不得自动提供工具")
  assert(api.nvim_buf_get_lines(state.wins.prompt.buf, 0, -1, false)[1] == "")
  send("测试错误恢复")
  assert(chat_text():find("离线测试错误", 1, true), "未展示请求错误")
  assert(api.nvim_buf_get_lines(state.wins.prompt.buf, 0, -1, false)[1] == "测试错误恢复", "失败时输入丢失")
  send("测试权限请求")
  assert(chat_text():find("已拒绝升级", 1, true) and scripted.responses[1] == "reject", "权限升级未拒绝")
  assert(#scripted.requests == 3)
  vim.o.columns, vim.o.lines = 80, 24
  state.layout:update()
  for _, w in pairs(state.wins) do
    assert(w:valid() and api.nvim_win_get_width(w.win) > 0 and api.nvim_win_get_height(w.win) > 0, "缩放后窗口不有效")
  end
  vim.cmd("AIWorkspace")
  assert(vim.wait(1500, function() return api.nvim_get_current_win() == original_win end), "未恢复原窗口")
  assert(vim.wait(1500, function() return state.layout.closed and state.session == nil end, 20), "关闭界面后会话残留")
  assert(vim.deep_equal(original_lines, api.nvim_buf_get_lines(original_buf, 0, -1, false)), "原文件内容变化")
  vim.o.columns, vim.o.lines = 55, 20
  local compact = assert(ui.open())
  assert(vim.tbl_count(compact.wins) == 2, "窄屏应只显示对话和输入")
  vim.cmd("AIWorkspace")
  assert(vim.wait(1500, function() return api.nvim_get_current_win() == original_win end))
  print("AI 工作台：四区/两区布局、离线流式多轮、错误恢复、拒绝权限、关闭与焦点恢复通过")
end
local ok, err = xpcall(main, debug.traceback)
if not ok then print(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
