-- 当前文件行号跳转；保留已实现的模糊文件搜索供后续使用。
local M = {}
local api = vim.api

local function parse(text)
  local query, line = vim.trim(text):match("^(.-):(%d+)$")
  if query then return query, tonumber(line) end
  return vim.trim(text):gsub(":$", ""), nil
end

local function jump_line(win, line)
  if not api.nvim_win_is_valid(win) then return end
  local buf = api.nvim_win_get_buf(win)
  api.nvim_win_call(win, function()
    vim.cmd("normal! m'")
    api.nvim_win_set_cursor(win, { math.max(1, math.min(line, api.nvim_buf_line_count(buf))), 0 })
    vim.cmd("normal! zv")
  end)
end

local function confirm(picker, _, action)
  local query, line = parse(picker.input:get())
  if line and query == "" then
    local win = picker.main
    if not api.nvim_win_is_valid(win) or vim.bo[api.nvim_win_get_buf(win)].buftype ~= "" then
      vim.notify("当前没有可跳转的文件", vim.log.levels.WARN)
      return
    end
    picker:close()
    vim.schedule(function() jump_line(win, line) end)
    return
  end
  if line then
    -- 行号只应用到本次确认的目标文件；原生跳转负责打开文件与跳转历史。
    local item = picker.list.selected[1] or picker:current()
    if #picker.list.selected > 1 then
      vim.notify("按行号跳转时请选择一个文件", vim.log.levels.WARN)
      return
    end
    if not item then return end
    local path = Snacks.picker.util.path(item)
    if not path then return end
    local buf = item.buf or vim.fn.bufadd(path)
    vim.fn.bufload(buf)
    item.pos = { math.max(1, math.min(line, api.nvim_buf_line_count(buf))), 0 }
  end
  require("snacks.picker.actions").jump(picker, nil, action or {})
end

-- Windows 自带的 find.exe 不是 POSIX find。没有 fd/rg 时不用它，
-- Git 项目复用 Snacks 的 Git 文件源；普通目录使用原生异步遍历。
local function native_files(opts, ctx)
  local root = ctx.filter.cwd
  return function(cb)
    local yield = require("snacks.picker.util.async").yielder(1)
    local stack = { "" }
    while #stack > 0 do
      local dir = table.remove(stack)
      local scan = vim.uv.fs_scandir(vim.fs.joinpath(root, dir))
      if scan then
        while true do
          local name, kind = vim.uv.fs_scandir_next(scan)
          if not name then break end
          if name:sub(1, 1) ~= "." then
            local relative = dir == "" and name or dir .. "/" .. name
            if kind == "directory" then
              stack[#stack + 1] = relative
            elseif kind == "file" or kind == "link" then
              cb({ text = relative, file = relative, cwd = root })
            end
          end
          yield()
        end
      end
    end
  end
end

local function file_finder(root)
  if vim.fn.executable("fd") == 1 or vim.fn.executable("fdfind") == 1 or vim.fn.executable("rg") == 1 then
    return "files"
  end
  if vim.fn.executable("git") == 1 and vim.fs.root(root, ".git") then
    return "git_files"
  end
  return native_files
end

function M.open()
  local name = api.nvim_buf_get_name(0)
  local cwd = name ~= "" and vim.fs.root(name, ".git") or nil
  cwd = cwd or vim.fn.getcwd()
  local finder = file_finder(cwd)
  return Snacks.picker.files({
    title = "快速跳转",
    cwd = cwd,
    finder = finder,
    untracked = true,
    -- Git 索引仍包含工作区中已删除的路径；与 fd/rg 一样仅显示实际文件。
    transform = finder == "git_files" and function(item, ctx)
      if not ctx.picker.opts.hidden and (item.file:match("^%.") or item.file:match("/%.")) then
        return false
      end
      local stat = vim.uv.fs_lstat(vim.fs.joinpath(item.cwd or cwd, item.file))
      return stat ~= nil and (stat.type == "file" or stat.type == "link")
    end or nil,
    prompt = "查找  ",
    layout = { preset = "vscode", layout = { width = 0.65, min_width = 24, max_width = 100 } },
    matcher = { fuzzy = true, file_pos = false },
    formatters = { file = { filename_first = true } },
    filter = {
      transform = function(picker, filter)
        local query, line = parse(filter.pattern)
        if line and query == "" then
          -- 单独输入行号时不候选其他文件；确认动作直接定位原编辑窗口。
          local win = picker.main
          query = api.nvim_win_is_valid(win) and vim.fn.fnamemodify(api.nvim_buf_get_name(api.nvim_win_get_buf(win)), ":t") or ""
        end
        filter.pattern = query
      end,
    },
    confirm = confirm,
    win = { input = { keys = { ["<Esc>"] = { "cancel", mode = { "n", "i" } } } } },
  })
end

return M
