-- 顶部居中的单行跳转浮窗：输入时预览，确认前不改变跳转历史。
local M = {}
local api = vim.api
local active

function M.open()
  if active and active.popup and active.popup:valid() then active.popup:focus(); return end
  local editor = api.nvim_get_current_win()
  local buf = api.nvim_win_get_buf(editor)
  if vim.bo[buf].buftype ~= "" or api.nvim_win_get_config(editor).relative ~= "" then
    vim.notify("当前没有可跳转的文件", vim.log.levels.WARN)
    return
  end
  if vim.o.columns < 22 or vim.o.lines < 8 then
    vim.notify("窗口太小，无法显示跳转输入框", vim.log.levels.WARN)
    return
  end

  local view = api.nvim_win_call(editor, vim.fn.winsaveview)
  local foldenable = vim.wo[editor].foldenable
  local state = { editor = editor, buf = buf, view = view }
  local function valid() return api.nvim_win_is_valid(editor) and api.nvim_win_get_buf(editor) == buf end
  local function restore()
    if not valid() then return end
    vim.wo[editor].foldenable = foldenable
    api.nvim_win_call(editor, function() vim.fn.winrestview(view) end)
  end
  local function target()
    if not valid() or not state.popup or not state.popup:valid() then return end
    local text = table.concat(api.nvim_buf_get_lines(state.popup.buf, 0, -1, false), "\n")
    local line = tonumber(vim.trim(text):match("^:?(%d+)$"))
    if line and line >= 1 then return math.min(line, api.nvim_buf_line_count(buf)) end
  end
  local function preview()
    if not valid() then return end
    local line = target()
    if not line then restore(); return end
    api.nvim_win_call(editor, function()
      if vim.fn.foldclosed(line) ~= -1 then vim.wo[editor].foldenable = false end
      api.nvim_win_set_cursor(editor, { line, 0 })
      vim.cmd("normal! zz")
    end)
    vim.cmd("redraw")
  end
  local function finish()
    local line = target()
    if not line then
      vim.notify("请输入正整数行号", vim.log.levels.WARN)
      return
    end
    state.confirmed = line
    state.popup:close()
  end

  -- 圆角浮窗只占一行输入，高度与位置独立于编辑器分屏。
  state.popup = Snacks.win({
    show = false, relative = "editor", position = "float", row = 1,
    width = function() return math.min(42, vim.o.columns - 4) end,
    height = 1, border = "rounded", title = " 跳转到行 ", title_pos = "center",
    footer = vim.o.columns >= 34 and " Enter 确认 · Esc 取消 " or nil, footer_pos = "center",
    backdrop = false, enter = true, text = { "" },
    bo = { buftype = "nofile", bufhidden = "wipe", swapfile = false, filetype = "personal_goto_line" },
    wo = { number = false, relativenumber = false, cursorline = false, signcolumn = "no", wrap = false,
      winhighlight = "Normal:NormalFloat,FloatBorder:Title,FloatTitle:Title,FloatFooter:Comment" },
    on_close = function()
      if state.popup and api.nvim_get_current_win() == state.popup.win and vim.fn.mode():sub(1, 1) == "i" then
        vim.cmd("stopinsert")
      end
      if active == state then active = nil end
      vim.schedule(function()
        if not valid() then return end
        restore()
        if state.confirmed then
          api.nvim_win_call(editor, function()
            vim.cmd("normal! m'")
            api.nvim_win_set_cursor(editor, { state.confirmed, 0 })
            vim.cmd("normal! zvzz")
          end)
        end
      end)
    end,
  })
  active = state
  state.popup:show()
  local input = state.popup.buf
  local opts = { buffer = input, silent = true, nowait = true }
  vim.keymap.set({ "n", "i" }, "<CR>", finish, opts)
  vim.keymap.set({ "n", "i" }, { "<Esc>", "<C-c>" }, function() state.popup:close() end, opts)
  vim.keymap.set("n", "q", function() state.popup:close() end, opts)
  state.popup:on({ "TextChanged", "TextChangedI", "TextChangedP" }, preview, { buf = true })
  -- 点击其他编辑窗口等离开输入框的操作按取消处理。
  state.popup:on("BufLeave", function()
    vim.schedule(function()
      if active == state and state.popup:valid() and api.nvim_get_current_win() ~= state.popup.win then
        state.popup:close()
      end
    end)
  end, { buf = true })
  vim.cmd("startinsert!")
end

return M
