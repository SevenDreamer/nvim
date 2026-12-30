-- 管理左右和底部窗口；左侧接入文件资源管理器。
local M = {}
local api = vim.api

local panels = {
  left = { title = "左侧栏", opened = "", closed = "" },
  bottom = { title = "底部面板", opened = "", closed = "" },
  right = { title = "右侧栏", opened = "", closed = "" },
}

local function find(side)
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].personal_panel_side == side then return win end
  end
end

function M.is_open(side)
  return find(side) ~= nil
end

-- 顶部布局按钮和快捷键菜单共用图标、状态与主题高亮。
function M.icon(side)
  local spec = assert(panels[side], "未知面板")
  local open = M.is_open(side)
  return { icon = open and spec.opened or spec.closed, hl = open and "Title" or "Comment" }
end

function M.toggle(side)
  local spec = assert(panels[side], "未知面板")
  if side == "left" then
    local explorer = require("config.explorer")
    if explorer.current() then
      explorer.close()
    elseif vim.o.columns < 45 then
      vim.notify("窗口太小，无法展开" .. spec.title, vim.log.levels.WARN)
    else
      explorer.open(math.max(12, math.min(28, math.floor(vim.o.columns * 0.22))))
    end
    require("lualine").refresh({ place = { "tabline" }, force = true })
    return
  end
  local win = find(side)
  if win then
    api.nvim_win_close(win, false)
  else
    if (side == "bottom" and vim.o.lines < 16) or (side ~= "bottom" and vim.o.columns < 45) then
      vim.notify("窗口太小，无法展开" .. spec.title, vim.log.levels.WARN)
      return
    end
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].filetype = "personal_panel_preview"
    api.nvim_buf_set_lines(buf, 0, -1, false, { "", "  " .. spec.title, "", "  暂未添加功能" })
    vim.bo[buf].modifiable = false
    local cfg = { split = side == "bottom" and "below" or side, win = -1 }
    if side == "bottom" then
      -- 底栏跟随中央编辑窗口，而不是占用左右侧栏的宽度。
      local editor = api.nvim_get_current_win()
      if vim.w[editor].personal_panel_side or api.nvim_win_get_config(editor).relative ~= "" then
        for _, candidate in ipairs(api.nvim_tabpage_list_wins(0)) do
          if not vim.w[candidate].personal_panel_side and api.nvim_win_get_config(candidate).relative == "" then
            editor = candidate
            break
          end
        end
      end
      cfg.win = editor
      cfg.height = math.max(4, math.min(9, math.floor(vim.o.lines * 0.24)))
    else
      cfg.width = math.max(12, math.min(28, math.floor(vim.o.columns * 0.22)))
    end
    local ok, new_win = pcall(api.nvim_open_win, buf, false, cfg)
    if not ok then
      api.nvim_buf_delete(buf, { force = true })
      vim.notify("无法展开" .. spec.title .. "：" .. tostring(new_win), vim.log.levels.WARN)
      return
    end
    vim.w[new_win].personal_panel_side = side
    -- 侧栏保留自身宽度，底栏保留自身高度；其余空间交给编辑区。
    -- 不关闭全局 equalalways，普通编辑分屏仍按 Neovim 默认规则布局。
    vim.wo[new_win].winfixwidth = side ~= "bottom"
    vim.wo[new_win].winfixheight = side == "bottom"
    vim.wo[new_win].number = false
    vim.wo[new_win].relativenumber = false
    vim.wo[new_win].signcolumn = "no"
    vim.wo[new_win].wrap = true
    vim.keymap.set("n", "q", function() M.toggle(side) end, { buffer = buf, silent = true, desc = "关闭面板" })
  end
  require("lualine").refresh({ place = { "tabline" }, force = true })
end

-- 每个 Lualine 组件用真实点击事件调用面板开关，状态图标随窗口变化。
function M.component(side)
  local spec = assert(panels[side], "未知面板")
  return {
    function() return M.icon(side).icon end,
    on_click = function(_, button)
      if button == "l" then M.toggle(side) end
    end,
    separator = "",
    padding = { left = 1, right = 1 },
    color = function()
      local group = M.icon(side).hl
      local hl = api.nvim_get_hl(0, { name = group, link = false })
      -- 图标底色与顶部栏留白一致，不继承 lualine_z 的彩色背景。
      local fill = api.nvim_get_hl(0, { name = "lualine_c_normal", link = false })
      return {
        fg = hl.fg and string.format("#%06x", hl.fg) or "#a6adc8",
        bg = fill.bg and string.format("#%06x", fill.bg) or "None",
      }
    end,
  }
end

-- 最后一个普通编辑窗口执行 :q/:wq 时，布局占位窗不应阻止退出。
-- 仍交给 Neovim 执行原始退出命令及未保存文件检查。
api.nvim_create_autocmd("QuitPre", {
  group = api.nvim_create_augroup("PersonalPanelQuit", { clear = true }),
  callback = function()
    local editor = api.nvim_get_current_win()
    local tab = api.nvim_get_current_tabpage()
    if vim.w[editor].personal_panel_side or api.nvim_win_get_config(editor).relative ~= "" then return end
    local opened = {}
    for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
      local side = vim.w[win].personal_panel_side
      if side then
        opened[#opened + 1] = {
          side = side,
          win = win,
          size = side == "bottom" and api.nvim_win_get_height(win) or api.nvim_win_get_width(win),
        }
      elseif win ~= editor and api.nvim_win_get_config(win).relative == "" then
        return -- 还有普通编辑窗口，保留布局。
      end
    end
    if #opened == 0 then return end
    for _, panel in ipairs(opened) do
      if panel.side == "left" then
        if not require("config.explorer").close() and api.nvim_win_is_valid(panel.win) then
          api.nvim_win_close(panel.win, false)
        end
      else
        api.nvim_win_close(panel.win, false)
      end
    end
    -- 若退出被未保存检查拒绝，则恢复原面板及尺寸；成功退出不执行恢复。
    vim.schedule(function()
      if not api.nvim_win_is_valid(editor) or api.nvim_get_current_tabpage() ~= tab
        or api.nvim_get_current_win() ~= editor then return end
      for _, panel in ipairs(opened) do
        if not find(panel.side) then
          M.toggle(panel.side)
          local win = find(panel.side)
          if win then
            if panel.side == "bottom" then api.nvim_win_set_height(win, panel.size)
            else api.nvim_win_set_width(win, panel.size) end
          end
        end
      end
    end)
  end,
})

return M
