-- 复用 Snacks 原生资源管理器，只负责与个人布局的桥接。
local M = {}
local api = vim.api

function M.editor_win()
  local wins = { api.nvim_get_current_win(), vim.fn.win_getid(vim.fn.winnr("#")) }
  vim.list_extend(wins, api.nvim_tabpage_list_wins(0))
  for _, win in ipairs(wins) do
    if api.nvim_win_is_valid(win) and not vim.w[win].personal_panel_side
      and api.nvim_win_get_config(win).relative == "" then return win end
  end
end

function M.current()
  return Snacks.picker.get({ source = "explorer" })[1]
end

local function refresh()
  vim.schedule(function()
    require("lualine").refresh({ place = { "tabline" }, force = true })
  end)
end

function M.open(width)
  local editor = M.editor_win()
  if not editor then return end
  local picker
  api.nvim_win_call(editor, function()
    local file = api.nvim_buf_get_name(api.nvim_win_get_buf(editor))
    local cwd = vim.fn.getcwd()
    if file ~= "" and vim.bo[api.nvim_win_get_buf(editor)].buftype == "" then
      cwd = vim.fs.root(file, ".git") or vim.fs.dirname(file) or cwd
    else
      cwd = vim.fs.root(cwd, ".git") or cwd
    end
    picker = Snacks.explorer({
      cwd = cwd,
      title = "资源管理器",
      enter = false,
      find = false, -- 分屏先显示，下一轮事件再启动文件扫描。
      -- 侧栏仅展示文件树，禁用在列表中打开搜索输入的默认键。
      win = { list = { keys = { i = false } } },
      layout = {
        preview = false,
        hidden = { "input" },
        layout = {
          position = "left", box = "vertical", backdrop = false,
          width = width, min_width = 12, height = 0, border = "none",
          { win = "list", border = "none" },
          { win = "preview", height = 0.4, border = "top" },
        },
      },
      on_show = function(p)
        -- Snacks 使用一个真实分屏作为锚点，文件树是它的子浮窗。
        -- 只标记真实分屏，宽度/退出逻辑仍由原来的面板模块管理。
        local root = p.layout.root.win
        vim.w[root].personal_panel_side = "left"
        vim.wo[root].winfixwidth = true
        refresh()
      end,
      on_close = function(p)
        -- 锁定版 Snacks 的 finder 结束回调可能在 close 的异步清理之后才执行。
        -- 关闭前先取消并等它退出，避免连续点击开关时 matcher 已被释放。
        p.find = function() end
        local finder, matcher = p.finder.task, p.matcher.task
        finder:abort()
        matcher:abort()
        if finder._co or matcher._co then
          vim.wait(200, function() return not finder._co and not matcher._co end, 5)
        end
        refresh()
      end,
    })
    if picker then
      picker:show()
      local p = picker
      vim.schedule(function()
        if not p.closed and p.layout and p.layout:valid() then p:find() end
      end)
    end
  end)
  return picker
end

function M.close()
  local p = M.current()
  if not p then return false end
  -- picker 自己清理任务与状态；同步关闭 layout 避免 :q 时分屏残留。
  p:close()
  if p.layout and not p.layout.closed then p.layout:close() end
  refresh()
  return true
end

return M