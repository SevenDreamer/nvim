-- AI 工作台视图：通过独立 Codex ACP 会话流式接收真实回复。
local M = {}
local current
local api = vim.api

-- habamax 的默认 FloatBorder 前景与背景相同；只为 AI 面板设置清晰边框。
local function define_highlights()
  local bg = api.nvim_get_hl(0, { name = "NormalFloat", link = false }).bg
  local light = vim.o.background == "light"
  api.nvim_set_hl(0, "AIWorkspaceBorder", { fg = light and "#315d99" or "#a5c5ff", bg = bg, bold = true, ctermfg = light and 25 or 153 })
  api.nvim_set_hl(0, "AIWorkspaceTitle", { fg = light and "#365580" or "#cdd6f4", bg = bg, bold = true, ctermfg = light and 25 or 153 })
end

local function pane(title, text, editable, footer)
  return Snacks.win({
    show = false, border = "rounded", title = " " .. title .. " ",
    text = text, footer = footer, backdrop = false,
    bo = { buftype = "nofile", swapfile = false, bufhidden = "wipe" },
    wo = { wrap = true, linebreak = true, number = false, relativenumber = false, signcolumn = "yes:1",
      winhighlight = "Normal:NormalFloat,NormalNC:NormalFloat,FloatBorder:AIWorkspaceBorder,FloatTitle:AIWorkspaceTitle,FloatFooter:AIWorkspaceTitle" },
    on_buf = function(win)
      vim.bo[win.buf].modifiable = editable or false
    end,
  })
end

local function set_text(win, lines)
  vim.bo[win.buf].modifiable = true
  api.nvim_buf_set_lines(win.buf, 0, -1, false, lines)
  vim.bo[win.buf].modifiable = false
end

local function valid(state)
  return current == state and state.layout and state.layout:valid()
end

local function append(state, text)
  if not valid(state) or not state.wins.chat:valid() or text == "" then return end
  local chat = state.wins.chat
  local row = api.nvim_buf_line_count(chat.buf) - 1
  local col = #api.nvim_buf_get_lines(chat.buf, row, row + 1, false)[1]
  vim.bo[chat.buf].modifiable = true
  api.nvim_buf_set_text(chat.buf, row, col, row, col, vim.split(text, "\n", { plain = true }))
  vim.bo[chat.buf].modifiable = false
  api.nvim_win_set_cursor(chat.win, { api.nvim_buf_line_count(chat.buf), 0 })
end

local function settings(state)
  if not valid(state) then return end
  local w = state.wins.settings
  if w and w:valid() then
    set_text(w, {
      "通路：Codex ACP",
      "模式：只读",
      "模型：" .. (state.model or "连接后获取"),
      "推理：" .. (state.effort or "默认"),
      "状态：" .. state.status,
      "上下文：不自动附加",
      "权限：拒绝升级",
      "",
      "l 连接 · m 切换模型",
    })
  end
  w = state.wins.sessions
  if w and w:valid() then
    set_text(w, {
      "󰭻 " .. (state.title or "当前会话"),
      "消息：" .. tostring(state.turns or 0),
      "",
      "n 新建会话",
      "暂未接入历史列表",
    })
  end
end

local function option_values(state, options)
  state.options = options or {}
  for _, item in ipairs(state.options) do
    if item.id == "model" then state.model = item.value
    elseif item.id == "thought_level" then state.effort = item.value end
  end
  settings(state)
end

local function fail(state, message, cancelled)
  if not valid(state) then return end
  state.task, state.busy, state.connecting = nil, false, false
  state.status = cancelled and "已停止" or "连接/请求失败"
  if not cancelled then
    local reason = tostring(message or "未知错误")
    reason = reason:gsub("[Bb]earer%s+[%w%._%-]+", "Bearer [已隐藏]"):sub(1, 450)
    append(state, "\n\n[请求失败] " .. reason .. "\n若提示未认证，请执行 :AICodexLogin 后重试。")
    local prompt = state.wins.prompt
    if state.last_prompt and prompt:valid() and vim.trim(table.concat(api.nvim_buf_get_lines(prompt.buf, 0, -1, false), "\n")) == "" then
      api.nvim_buf_set_lines(prompt.buf, 0, -1, false, vim.split(state.last_prompt, "\n", { plain = true }))
    end
  else
    append(state, "\n\n[已停止回复]")
  end
  settings(state)
end

local function ensure_session(state)
  if state.session then return state.session end
  local ok, session, err = pcall(require("ai.codex").new, {
    text = function(data)
      if not valid(state) then return end
      if state.status ~= "正在回答" then
        state.status = "正在回答"
        settings(state)
      end
      state.streamed = true
      append(state, data.text or "")
    end,
    done = function(data)
      if not valid(state) then return end
      if not state.streamed and data.text then append(state, data.text) end
      state.task, state.busy, state.connecting = nil, false, false
      state.status, state.last_prompt = "已连接", nil
      settings(state)
    end,
    error = function(data)
      fail(state, data.message, data.cancelled)
    end,
    options = function(data) if valid(state) then option_values(state, data.options) end end,
    title = function(data) if valid(state) then state.title = data.title; settings(state) end end,
  }, state.backend_opts)
  if not ok or not session then
    state.status = "未连接"
    settings(state)
    vim.notify(ok and tostring(err) or tostring(session), vim.log.levels.WARN)
    return
  end
  state.session = session
  return session
end

local function connect(state)
  if state.busy or state.connecting then return end
  local session = ensure_session(state)
  if not session then return end
  state.connecting, state.status = true, "正在连接"
  settings(state)
  vim.async.run(function()
    local ok, err = vim.async.await(session:connect())
    if not valid(state) or state.session ~= session then return end
    state.connecting = false
    if ok then
      state.status = "已连接"
      option_values(state, session.options)
    else
      fail(state, err, false)
    end
  end)
end

local function select_model(state)
  if state.busy or state.connecting then return end
  local session = state.session
  if not session then connect(state); return end
  local model
  for _, option in ipairs(state.options or {}) do if option.id == "model" then model = option; break end end
  if not model or not model.choices or #model.choices == 0 then
    vim.notify("请先连接 Codex 获取模型列表。"); return
  end
  vim.ui.select(model.choices, { prompt = "选择 Codex 模型", format_item = function(item) return item.name or item.value end }, function(choice)
    if not choice or not valid(state) or state.busy or state.session ~= session then return end
    state.connecting = true
    vim.async.run(function()
      local ok, err = vim.async.await(session:set_option({ id = "model", value = choice.value }))
      if not valid(state) or state.session ~= session then return end
      state.connecting = false
      if ok then option_values(state, session.options) else vim.notify(tostring(err), vim.log.levels.WARN) end
    end)
  end)
end

local function submit(state)
  if state.busy or state.connecting then return end
  local prompt = state.wins.prompt
  local text = table.concat(api.nvim_buf_get_lines(prompt.buf, 0, -1, false), "\n")
  if vim.trim(text) == "" then return end
  local session = ensure_session(state)
  if not session then return end
  state.busy, state.streamed, state.last_prompt = true, false, text
  state.turns = state.turns + 1
  state.status = "等待回复"
  settings(state)
  append(state, "\n\n你\n" .. text .. "\n\nCodex\n")
  api.nvim_buf_set_lines(prompt.buf, 0, -1, false, { "" })
  local ok, task = pcall(session.prompt, session, { content = text })
  if not ok then fail(state, task, false)
  elseif state.busy then state.task = task end
end

local function stop(state)
  if state.task then state.task:close()
  elseif state.connecting and state.session then
    local session = state.session
    state.session, state.connecting, state.status = nil, false, "已停止"
    session:close()
    settings(state)
  end
end

local function reset(state)
  if state.busy or state.connecting then return end
  if state.session then state.session:close() end
  state.session, state.title, state.model, state.effort, state.options = nil, nil, nil, nil, nil
  state.turns, state.status = 0, "未连接"
  set_text(state.wins.chat, { "Codex ACP", "", "输入消息后开始新会话。" })
  settings(state)
end


function M.open(opts)
  if current and current.layout:valid() then return current end
  if vim.o.columns < 32 or vim.o.lines < 12 then
    vim.notify("请增大窗口后打开 AI 工作台", vim.log.levels.WARN)
    return
  end
  define_highlights()
  local origin = api.nvim_get_current_win()
  local wide = vim.o.columns >= 70 and vim.o.lines >= 20
  opts = opts or {}
  local state = { origin = origin, wins = {}, backend_opts = opts, status = "未连接", turns = 0 }
  state.wins.chat = pane("对话", {
    "Codex ACP", "",
    "输入消息开始对话，或在模型设置中先连接。",
    "使用 ChatGPT 账号，只读模式；不自动附加编辑文件。",
    "若未登录，请执行 :AICodexLogin。",
  }, false)
  state.wins.prompt = pane("输入消息", { "" }, true, " Ctrl-s 发送 · Ctrl-c 停止 · q 退出 ")
  if wide then
    state.wins.settings = pane("模型设置", { "通路：Codex ACP", "状态：未连接" }, false)
    state.wins.sessions = pane("会话", { "󰭻 当前会话" }, false)
  end

  local left = { box = "vertical", width = wide and 0.68 or 0,
    { win = "chat" },
    { win = "prompt", height = 2 },
  }
  local box = { box = "horizontal", position = "float", width = 0.88, height = 0.82,
    backdrop = 60, border = "none", left,
  }
  if wide then
    box[#box + 1] = { box = "vertical", { win = "settings", height = 0.39 }, { win = "sessions" } }
  end
  state.layout = Snacks.layout.new({
    show = false, wins = state.wins, layout = box,
    on_close = function()
      if current == state then
        current = nil
        if state.session then state.session:close(); state.session = nil end
        if api.nvim_win_is_valid(origin) then api.nvim_set_current_win(origin) end
      end
    end,
  })
  current = state
  state.layout:show()
  settings(state)

  local order = wide and { "chat", "prompt", "settings", "sessions" } or { "chat", "prompt" }
  local function cycle(step)
    local idx = 1
    for i, name in ipairs(order) do
      if api.nvim_get_current_win() == state.wins[name].win then idx = i; break end
    end
    local target = state.wins[order[(idx - 1 + step) % #order + 1]]
    if target:valid() then api.nvim_set_current_win(target.win) end
  end
  for _, name in ipairs(order) do
    local win = state.wins[name]
    local opts = { buffer = win.buf, silent = true, nowait = true }
    vim.keymap.set("n", { "q", "<Esc>" }, function() state.layout:close() end, opts)
    vim.keymap.set("n", "<Tab>", function() cycle(1) end, opts)
    vim.keymap.set("n", "<S-Tab>", function() cycle(-1) end, opts)
  end
  vim.keymap.set({ "n", "i" }, "<C-s>", function() submit(state) end, {
    buffer = state.wins.prompt.buf, silent = true, desc = "发送 AI 消息",
  })
  vim.keymap.set("n", "<CR>", function() submit(state) end, { buffer = state.wins.prompt.buf, silent = true })
  vim.keymap.set({ "n", "i" }, "<C-c>", function() stop(state) end, { buffer = state.wins.prompt.buf, silent = true, desc = "停止回复" })
  if wide then
    local settings_buf = state.wins.settings.buf
    vim.keymap.set("n", "l", function() connect(state) end, { buffer = settings_buf, desc = "连接 Codex" })
    vim.keymap.set("n", "m", function() select_model(state) end, { buffer = settings_buf, desc = "切换模型" })
    vim.keymap.set("n", "n", function() reset(state) end, { buffer = state.wins.sessions.buf, desc = "新建会话" })
  end
  api.nvim_set_current_win(state.wins.prompt.win)
  return state
end

function M.toggle()
  if current and current.layout:valid() then current.layout:close(); return end
  return M.open()
end

return M
