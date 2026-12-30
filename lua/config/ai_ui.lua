-- AI 工作台界面原型：只演示 UI，不连接模型、不读取项目文件。
local M = {}
local current
local api = vim.api

-- habamax 的默认 FloatBorder 前景与背景相同；只为 AI 面板设置清晰边框。
local function define_highlights()
  local bg = api.nvim_get_hl(0, { name = "NormalFloat", link = false }).bg
  local light = vim.o.background == "light"
  api.nvim_set_hl(0, "AIWorkspaceBorder", { fg = light and "#426ca9" or "#8aa9ef", bg = bg, ctermfg = light and 25 or 111 })
  api.nvim_set_hl(0, "AIWorkspaceTitle", { fg = light and "#365580" or "#b8c8ef", bg = bg, bold = true, ctermfg = light and 25 or 153 })
end

local function pane(title, text, editable, footer)
  return Snacks.win({
    show = false, border = "rounded", title = " " .. title .. " ",
    text = text, footer = footer, backdrop = false,
    bo = { buftype = "nofile", swapfile = false, bufhidden = "wipe" },
    wo = { wrap = true, linebreak = true, number = false, relativenumber = false, signcolumn = "no",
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

local function submit(state)
  local prompt = state.wins.prompt
  local text = api.nvim_buf_get_lines(prompt.buf, 0, -1, false)
  if vim.trim(table.concat(text, "\n")) == "" then return end
  local chat = state.wins.chat
  local lines = api.nvim_buf_get_lines(chat.buf, 0, -1, false)
  vim.list_extend(lines, { "", "你" })
  vim.list_extend(lines, text)
  vim.list_extend(lines, { "", "助手 · 界面预览", "消息已添加到本地预览，尚未连接模型。" })
  set_text(chat, lines)
  api.nvim_buf_set_lines(prompt.buf, 0, -1, false, { "" })
  api.nvim_win_set_cursor(chat.win, { #lines, 0 })
end

function M.open()
  if current and current.layout:valid() then return current end
  if vim.o.columns < 32 or vim.o.lines < 12 then
    vim.notify("请增大窗口后打开 AI 工作台", vim.log.levels.WARN)
    return
  end
  define_highlights()
  local origin = api.nvim_get_current_win()
  local wide = vim.o.columns >= 70 and vim.o.lines >= 20
  local state = { origin = origin, wins = {} }
  state.wins.chat = pane("对话 · 预览", {
    "助手", "",
    "你好，这里是 AI 工作台的界面原型。",
    "你可以输入文字，预览对话的显示效果。",
    "",
    "此处尚未连接 CodeCompanion 或任何模型。",
  }, false)
  state.wins.prompt = pane("输入消息", { "" }, true, " Ctrl-s · 提交预览  Tab · 切换  q · 退出 ")
  if wide then
    state.wins.settings = pane("模型设置", {
      "模式：普通对话",
      "模型：未连接",
      "上下文：关闭",
      "工具：禁用",
    }, false)
    state.wins.sessions = pane("历史会话", {
      "󰭻 当前预览",
      "",
      "（会话示例，未接模型）",
    }, false)
  end

  local left = { box = "vertical", width = wide and 0.68 or 0,
    { win = "chat" },
    { win = "prompt", height = 5 },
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
        if api.nvim_win_is_valid(origin) then api.nvim_set_current_win(origin) end
      end
    end,
  })
  current = state
  state.layout:show()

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
    buffer = state.wins.prompt.buf, silent = true, desc = "提交本地预览",
  })
  vim.keymap.set("n", "<CR>", function() submit(state) end, { buffer = state.wins.prompt.buf, silent = true })
  api.nvim_set_current_win(state.wins.prompt.win)
  return state
end

function M.toggle()
  if current and current.layout:valid() then current.layout:close(); return end
  return M.open()
end

return M
