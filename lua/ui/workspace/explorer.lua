-- 复用 Snacks 原生资源管理器，只负责与个人布局的桥接。
local M = {}
local api = vim.api
local windows = require("ui.workspace.windows")

function M.current()
  return Snacks.picker.get({ source = "explorer" })[1]
end

-- 使用实际 Picker 状态，原生单键和 Leader 别名切换时图标自然同步。
function M.filter_icon(field)
  local p = M.current()
  local enabled = p and p.opts[field] == true
  return { icon = enabled and "󰔡" or "󰔢", hl = enabled and "Title" or "Comment" }
end

local function refresh()
  vim.schedule(function()
    require("lualine").refresh({ place = { "tabline" }, force = true })
  end)
end

function M.open(width)
  local editor = windows.editor()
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
      -- Leader 别名只存在于文件树缓冲区；原生文件操作键继续可用。
      -- p 已是全局面板组，局部粘贴使用 v，避免抢占全局快捷键。
      win = { list = { keys = {
        i = false,
        ["<leader>a"] = { "explorer_add", desc = "新建文件/目录" },
        ["<leader>r"] = { "explorer_rename", desc = "重命名" },
        ["<leader>d"] = { "explorer_del", desc = "删除文件" },
        ["<leader>c"] = { "explorer_copy", desc = "复制文件" },
        ["<leader>m"] = { "explorer_move", desc = "移动文件" },
        ["<leader>y"] = { "explorer_yank", desc = "复制路径" },
        ["<leader>v"] = { "explorer_paste", desc = "粘贴文件" },
        ["<leader>u"] = { "explorer_update", desc = "刷新文件树" },
        ["<leader>H"] = { "toggle_hidden", desc = "切换隐藏文件" },
        ["<leader>I"] = { "toggle_ignored", desc = "切换忽略文件" },
        ["<leader>Z"] = { "explorer_close_all", desc = "折叠全部目录" },
        ["<leader>/"] = { "picker_grep", desc = "搜索目录内容" },
        ["<leader>q"] = { "cancel", desc = "关闭资源管理器" },
      } } },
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