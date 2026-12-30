-- 文件搜索暂未绑定快捷键，直接验证保留的模糊搜索模块。
local a = vim.api
local cases = {
  { query = "kymps:3", file = "keymaps.lua", line = 3 },
  { query = ":7", file = "keymaps.lua", line = 7 },
  { query = "rdme:5", file = "README.md", line = 5 },
  { query = ":999999", file = "README.md", eof = true },
  { query = "init.lua:2", file = "init.lua", line = 2 },
  { query = "kymps", file = "keymaps.lua" },
  { query = "___no_such_file___", cancel = true, file = "keymaps.lua" },
}
local function guard(fn)
  return function()
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print(err); vim.cmd("cquit 1") end
  end
end
local function next_case(i)
  local case = cases[i]
  if not case then print("模糊文件搜索、行号后缀、当前文件定位和取消通过"); vim.cmd("qa!"); return end
  local editor = a.nvim_get_current_win()
  local original = a.nvim_win_get_buf(editor)
  local pos = a.nvim_win_get_cursor(editor)
  require("config.quick_open").open()
  vim.defer_fn(guard(function()
    local picker = assert(Snacks.picker.get({source="files"})[1], "未开启搜索器")
    assert(picker.input.win:valid() and picker.opts.matcher.fuzzy and picker.opts.title == "快速跳转")
    a.nvim_input(case.query)
    vim.defer_fn(guard(function()
      assert(picker.input:get() == case.query, "查询输入不符")
      if case.cancel then
        a.nvim_input(vim.keycode("<Esc>"))
      else
        if case.query:sub(1,1) ~= ":" then
          local item = assert(picker:current(), "没有找到目标文件")
          assert(vim.fn.fnamemodify(item.file, ":t") == case.file, "模糊搜索匹配错误")
        end
        a.nvim_input(vim.keycode("<CR>"))
      end
      vim.defer_fn(guard(function()
        assert(picker.closed, "搜索窗口未关闭")
        assert(vim.fn.expand("%:t") == case.file, "打开的文件错误：" .. vim.fn.expand("%:t"))
        if case.line then assert(vim.fn.line(".") == case.line, "跳转行号错误") end
        if case.eof then assert(vim.fn.line(".") == a.nvim_buf_line_count(0), "越界行号应跳到文件末尾") end
        if case.cancel then assert(a.nvim_get_current_win() == editor and a.nvim_get_current_buf() == original and vim.deep_equal(pos, a.nvim_win_get_cursor(editor)), "取消搜索后编辑状态改变") end
        print("快速跳转通过：" .. case.query)
        next_case(i+1)
      end), 400)
    end), 650)
  end), 650)
end
vim.defer_fn(guard(function()
  -- 测试使用实际仓库中的已知文件，避免修改源文件。
  vim.o.columns, vim.o.lines = 100, 35
  assert(vim.fn.maparg("<C-p>", "n") == "", "不应覆盖原生 Ctrl+P")
  assert(not Snacks.config.picker.ui_select, "不应替换全局 vim.ui.select")
  next_case(1)
end), 400)
