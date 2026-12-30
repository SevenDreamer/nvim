-- 复用 Lualine 原生 buffers 绘制，仅筛选编辑文件并保持真实编辑窗口高亮。
-- 原版在焦点落到未列出的临时缓冲区时也会强行插入当前缓冲区。
local Base = require("lualine.components.buffers")
local M = Base:extend()
local api = vim.api

local function is_editor_buffer(buf)
  if not api.nvim_buf_is_valid(buf) then return false end
  local bo = vim.bo[buf]
  return bo.buftype == "" or bo.buftype == "help" or bo.filetype == "snacks_dashboard"
end

local function editor_win()
  local wins = { api.nvim_get_current_win(), vim.fn.win_getid(vim.fn.winnr("#")) }
  vim.list_extend(wins, api.nvim_tabpage_list_wins(0))
  for _, win in ipairs(wins) do
    if api.nvim_win_is_valid(win) and api.nvim_win_get_config(win).relative == ""
      and is_editor_buffer(api.nvim_win_get_buf(win)) then return win end
  end
end

local function candidates()
  local win = editor_win()
  local active = win and api.nvim_win_get_buf(win)
  local buffers = {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if is_editor_buffer(buf) and (vim.bo[buf].buflisted or buf == active) then buffers[#buffers + 1] = buf end
  end
  table.sort(buffers)
  return buffers, active or buffers[1]
end

function M:init(options)
  -- 保留原组件的高亮、文件图标、修改标记与宽度裁剪。
  options.component_name = "buffers"
  Base.init(self, options)
end

function M:buffers()
  local result, active = candidates()
  Base.bufpos2nr = result
  local entries = {}
  for i, buf in ipairs(result) do
    local entry = self:new_buffer(buf, i)
    entry.is_current = function() return buf == active end
    -- 点击文件标签时导航到编辑区，不把文件加载到浮窗或占位面板。
    entry.configure_mouse_click = function(_, name)
      return string.format("%%%d@v:lua.require'lualine.components.editor_buffers'.switch@%s%%T", buf, name)
    end
    entries[#entries + 1] = entry
  end
  return entries
end

function M:update_status()
  local buffers = candidates()
  if #buffers == 0 then return "" end
  return Base.update_status(self)
end

function M.switch(buf, _, button)
  if button ~= "l" or not is_editor_buffer(buf) or vim.fn.getcmdwintype() ~= "" then return end
  local win = editor_win()
  if not win then return end
  -- 如点击时正在输入临时浮窗，先切回真实编辑窗口。
  api.nvim_set_current_win(win)
  local ok, err = pcall(vim.cmd.buffer, buf)
  if not ok then vim.notify(tostring(err), vim.log.levels.WARN) end
end

return M
