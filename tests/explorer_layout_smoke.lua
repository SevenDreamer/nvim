-- 检查真实分屏尺寸、Tabline 对齐、纯文件树和全局状态栏，不仅检查字符串配置。
local a = vim.api
local panels = require("ui.workspace.panels")
local ll = require("lualine")
local function tabline()
  ll.refresh({place={"tabline"},force=true})
  return a.nvim_eval_statusline(vim.o.tabline,{use_tabline=true,maxwidth=vim.o.columns}).str
end
local function run()
  vim.o.columns, vim.o.lines = 120, 40
  local editor = a.nvim_get_current_win()
  local function check()
    local p = assert(require("ui.workspace.explorer").current())
    local root, input, list = p.layout.root.win,p.input.win.win,p.list.win.win
    local pos = a.nvim_win_get_position(editor)
    local rpos = a.nvim_win_get_position(root)
    local lpos = a.nvim_win_get_position(list)
    assert(vim.o.laststatus==3 and not vim.o.ruler,"应使用全局状态栏")
    assert(pos[2]==a.nvim_win_get_width(root)+1 and require("ui.components.tabline").offset()==pos[2],"Tabline 偏移与实际编辑区不符")
    local line=tabline()
    local name_at=assert(line:find("init.lua",1,true),line)
    local before=vim.fn.strdisplaywidth(line:sub(1,name_at-1))
    assert(before>=pos[2] and before<=pos[2]+6,"文件标签没有对齐编辑区："..line)
    assert(line:find("资源管理器",1,true) or line:find("文件",1,true),"侧栏标题未显示")
    assert(not input or not a.nvim_win_is_valid(input),"不应显示搜索框")
    assert(lpos[1]==rpos[1],"文件树顶部未填满侧栏")
    assert(lpos[1]+a.nvim_win_get_height(list)==rpos[1]+a.nvim_win_get_height(root),"文件树底部未填满侧栏")
    assert(rpos[1]+a.nvim_win_get_height(root)==vim.o.lines-vim.o.cmdheight-1,"侧栏底部未到全局状态栏")
    return p, root
  end
  panels.toggle("left")
  assert(vim.wait(2000,function() local p=require("ui.workspace.explorer").current();return p and p.list:count()>0 and not p:is_active() end,20))
  local p, root=check()
  p:focus("list")
  ll.refresh({place={"statusline"},force=true})
  local status=a.nvim_eval_statusline(vim.wo[editor].statusline,{winid=editor,maxwidth=120}).str
  assert(status:find("init.lua",1,true) and status:find("Normal",1,true),"资源管理器焦点抢占了状态栏")
  a.nvim_set_current_win(editor)
  a.nvim_win_set_width(root,32)
  vim.wait(150)
  check()
  panels.toggle("right");panels.toggle("bottom")
  vim.wait(150)
  -- 底栏会缩小中间编辑区，左树仍延伸到全局状态栏。
  check()
  panels.toggle("bottom");panels.toggle("right");panels.toggle("left")
  local current=tabline()
  assert(not current:find("资源管理器",1,true) and require("ui.components.tabline").offset()==0)
  vim.o.columns=60
  panels.toggle("left")
  vim.wait(200)
  check()
  panels.toggle("left")
  print("纯文件树、标签与分屏对齐、全高树、全局状态栏和窄屏通过")
  vim.cmd("qa!")
end
vim.defer_fn(function()
  local ok,err=xpcall(run,debug.traceback)
  if not ok then print(err);vim.cmd("cquit 1") end
end,500)
vim.defer_fn(function() print("界面布局验收超时");vim.cmd("cquit 1") end,15000)