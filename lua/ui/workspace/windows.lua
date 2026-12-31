-- 工作区公共窗口判断：辅助面板和浮窗不应被当作普通编辑窗口。
local M = {}
local api = vim.api

function M.is_editor(win)
  return api.nvim_win_is_valid(win) and not vim.w[win].personal_panel_side
    and api.nvim_win_get_config(win).relative == ""
end

-- 优先当前编辑区，其次上一个窗口；始终限制在当前标签页。
function M.editor(predicate)
  local tab = api.nvim_get_current_tabpage()
  local wins = { api.nvim_get_current_win(), vim.fn.win_getid(vim.fn.winnr("#")) }
  vim.list_extend(wins, api.nvim_tabpage_list_wins(tab))
  for _, win in ipairs(wins) do
    if M.is_editor(win) and api.nvim_win_get_tabpage(win) == tab
      and (not predicate or predicate(win)) then return win end
  end
end

return M
