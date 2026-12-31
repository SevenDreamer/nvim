-- 文件搜索暂未绑定快捷键，直接验证保留的模糊搜索模块。
local a = vim.api
local fixture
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
  if not case then
    if fixture then
      vim.cmd.enew()
      vim.cmd.cd(vim.fn.stdpath("config"))
      vim.fn.delete(fixture, "rf") -- 仅清理本测试新建的目录
    end
    print("模糊文件搜索、行号后缀、当前文件定位和取消通过")
    vim.cmd("qa!")
    return
  end
  local editor = a.nvim_get_current_win()
  local original = a.nvim_win_get_buf(editor)
  local pos = a.nvim_win_get_cursor(editor)
  require("ui.pickers.quick_open").open()
  vim.defer_fn(guard(function()
    local picker = assert(Snacks.picker.get({source="files"})[1], "未开启搜索器")
    assert(picker.input.win:valid() and picker.opts.matcher.fuzzy and picker.opts.title == "快速跳转")
    if vim.g.quick_open_test_no_backend == 1 then
      assert(picker.opts.finder == "git_files", "缺少搜索工具时应使用 Git 文件源")
    elseif vim.g.quick_open_test_native == 1 then
      assert(type(picker.opts.finder)=="function", "普通目录应使用原生文件源")
    end
    a.nvim_input(case.query)
    vim.defer_fn(guard(function()
      assert(picker.input:get() == case.query, "查询输入不符")
      if i == 1 and vim.g.quick_open_test_no_backend == 1 then
        local files = {}
        for _, item in ipairs(picker.finder.items) do
          files[vim.fn.fnamemodify(item.file, ":t")] = true
        end
        assert(files["keymaps.lua"] and files["中文 空格.lua"], "Git 回退应包含跟踪和未跟踪文件")
        assert(not files["ignored.lua"] and not files["deleted.lua"] and not files[".gitignore"], "不应显示被忽略、已删除或隐藏的文件")
      end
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
  -- 只在隔离的测试进程中模拟 fd/rg 未安装，不修改系统 PATH。
  if vim.g.quick_open_test_no_backend == 1 or vim.g.quick_open_test_native == 1 then
    local executable = vim.fn.executable
    vim.fn.executable = function(cmd)
      if cmd == "fd" or cmd == "fdfind" or cmd == "rg" then return 0 end
      return executable(cmd)
    end
  end
  if vim.g.quick_open_test_native == 1 or vim.g.quick_open_test_no_backend == 1 then
    fixture = vim.fn.tempname()
    vim.fn.mkdir(vim.fs.joinpath(fixture, "lua", "config"),"p")
    local lines = {"1","2","3","4","5","6","7","8"}
    for _, file in ipairs({"init.lua","README.md","lua/config/keymaps.lua","中文 空格.lua"}) do
      vim.fn.writefile(lines,vim.fs.joinpath(fixture,file))
    end
    if vim.g.quick_open_test_no_backend == 1 then
      local function git(...)
        local args = { "git", "-C", fixture }
        vim.list_extend(args, { ... })
        local result = vim.system(args, { text = true }):wait()
        assert(result.code == 0, result.stderr)
      end
      git("init", "-q")
      vim.fn.writefile({ "ignored.lua" }, vim.fs.joinpath(fixture, ".gitignore"))
      vim.fn.writefile(lines, vim.fs.joinpath(fixture, "deleted.lua"))
      git("add", "--", ".gitignore", "deleted.lua", "init.lua", "README.md", "lua/config/keymaps.lua")
      vim.fn.delete(vim.fs.joinpath(fixture, "deleted.lua"))
      vim.fn.writefile(lines, vim.fs.joinpath(fixture, "ignored.lua"))
    end
    cases[#cases+1] = { query = "中文 空格:2", file = "中文 空格.lua", line = 2 }
    vim.cmd.cd(fixture)
    vim.cmd.edit("init.lua")
  end
  -- 测试使用实际仓库或临时目录中的已知文件，避免修改源文件。
  vim.o.columns, vim.o.lines = 100, 35
  assert(vim.fn.maparg("<C-p>", "n") == "", "不应覆盖原生 Ctrl+P")
  assert(not Snacks.config.picker.ui_select, "不应替换全局 vim.ui.select")
  next_case(1)
end), 400)
