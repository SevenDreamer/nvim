-- 真实 Snacks 资源管理器：文件树、目录展开、文件操作和现有面板集成。
local a, uv = vim.api, vim.uv
local panels = require("ui.workspace.panels")
local root = vim.fn.tempname()
local function write(path)
  vim.fn.writefile({"test"}, vim.fs.joinpath(root, path))
end
local function run()
  vim.o.columns, vim.o.lines = 120, 40
  vim.fn.mkdir(vim.fs.joinpath(root, "folder"), "p")
  assert(vim.system({"git","init","-q",root}):wait().code==0, "临时 Git 仓库初始化失败")
  write("a.txt"); write("folder/child.lua"); write(".hidden"); write("ignored.txt")
  vim.fn.writefile({"ignored.txt"}, vim.fs.joinpath(root, ".gitignore"))
  vim.cmd.edit({args={vim.fs.joinpath(root,"a.txt")}})
  local editor = a.nvim_get_current_win()
  a.nvim_feedkeys(" pl", "mx", false)
  local p = assert(require("ui.workspace.explorer").current(), "未启动 Snacks.explorer")
  assert(p.opts.source=="explorer" and p.opts.tree and p.opts.watch and p.opts.git_status)
  assert(a.nvim_get_current_win()==editor and panels.is_open("left"))
  local function locate(name)
    for i=1,p.list:count() do
      local item = p.list:get(i)
      if item and vim.fs.basename(item.file)==name then return i end
    end
  end
  local function wait_for(name, present)
    assert(vim.wait(2500,function() return (locate(name)~=nil)==present end,20), name)
  end
  local function select(name)
    p:focus("list")
    assert(vim.wait(2500,function()
      local i = locate(name)
      if not i or p:is_active() then return false end
      p.list:move(i,true,true)
      return p:current() and vim.fs.basename(p:current().file)==name
    end,30), "无法选中 " .. name)
  end
  local function key(k)
    a.nvim_feedkeys(a.nvim_replace_termcodes(k,true,false,true),"mx",false)
  end
  wait_for("folder",true); wait_for("a.txt",true)
  assert(p.opts.hidden and p.opts.ignored, "资源管理器默认应显示隐藏与忽略文件")
  wait_for(".hidden",true); wait_for("ignored.txt",true)
  assert(not locate("child.lua"))
  select("folder"); key("<CR>"); wait_for("child.lua",true)
  select("child.lua"); key("<CR>")
  assert(vim.wait(2000,function() return vim.fs.basename(a.nvim_buf_get_name(a.nvim_win_get_buf(editor)))=="child.lua" end,20))
  assert(a.nvim_get_current_win()==editor and panels.is_open("left"))
  select("folder"); key("h"); wait_for("child.lua",false)
  key("H"); wait_for(".hidden",false); key(" H"); wait_for(".hidden",true)
  key(" I"); wait_for("ignored.txt",false); key("I"); wait_for("ignored.txt",true)
  write("new.txt"); key("u"); wait_for("new.txt",true)
  -- 通过真实按键检查创建文件；拦截交互输入只为提供测试文件名。
  select("a.txt")
  local original = Snacks.input
  Snacks.input = function(_,cb) cb("created.txt") end
  key("a")
  Snacks.input = original
  assert(vim.wait(2000,function() return uv.fs_stat(vim.fs.joinpath(root,"created.txt"))~=nil end,20))
  wait_for("created.txt",true)
  select("created.txt")
  original = vim.ui.input
  vim.ui.input = function(_,cb) cb("renamed.txt") end
  key(" r") -- Leader 局部别名复用原生重命名动作。
  vim.ui.input = original
  assert(vim.wait(2000,function() return uv.fs_stat(vim.fs.joinpath(root,"renamed.txt"))~=nil end,20))
  assert(not uv.fs_stat(vim.fs.joinpath(root,"created.txt")))
  wait_for("renamed.txt",true)
  select("renamed.txt")
  original = Snacks.input
  Snacks.input = function(_,cb) cb("copied.txt") end
  key("c")
  Snacks.input = original
  wait_for("copied.txt",true)
  assert(uv.fs_stat(vim.fs.joinpath(root,"copied.txt")))
  select("copied.txt")
  -- 其余操作使用官方默认映射，不覆盖其行为。
  local mappings = {}
  for _, m in ipairs(a.nvim_buf_get_keymap(p.list.win.buf, "n")) do mappings[m.lhs]=true end
  for _, k in ipairs({"a","r","d","c","m","y","p","u","H","I"}) do assert(mappings[k], "缺少快捷键 "..k) end
  key(" q") -- 文件树内关闭面板，不调用全局退出窗口。
  assert(vim.wait(2000,function() return not panels.is_open("left") and not require("ui.workspace.explorer").current() end,20))
  assert(a.nvim_win_is_valid(editor))
  -- 文件扫描尚未完成时快速关闭再打开，不能残留分屏或出现异步错误。
  for i=1,12 do
    panels.toggle("left")
    vim.wait(i % 4)
    panels.toggle("left")
    vim.wait(i % 5)
    assert(not panels.is_open("left"))
  end
  vim.wait(200)
  assert(vim.v.errmsg=="",vim.v.errmsg)
  vim.fn.delete(root,"rf") -- 仅删除本测试创建的临时目录
  print("Snacks.explorer：真实文件树、文件打开、目录展开、隐藏、刷新、创建、重命名、复制及操作快捷键通过")
  vim.cmd("qa!")
end
vim.defer_fn(function()
  local ok, err = xpcall(run,debug.traceback)
  if not ok then print(err); vim.cmd("cquit 1") end
end,500)
vim.defer_fn(function() print("资源管理器验收超时"); vim.cmd("cquit 1") end,20000)