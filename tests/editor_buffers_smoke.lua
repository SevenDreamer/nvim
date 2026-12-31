-- 真实 tabline 渲染：隐藏临时浮窗、侧栏、命令历史，保留编辑文件与真实未命名缓冲区。
local a = vim.api
local ll = require("lualine")
local panels = require("ui.workspace.panels")
local function guard(fn)
  return function()
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print(err); vim.cmd("cquit 1") end
  end
end
local function tabline()
  ll.refresh({place={"tabline"}, force=true})
  return a.nvim_eval_statusline(vim.o.tabline, {use_tabline=true, maxwidth=120}).str
end
local function files_only()
  local text = tabline()
  assert(text:find("init.lua", 1, true) and text:find("keymaps.lua", 1, true), "普通文件标签缺失")
  assert(not text:find("[No Name]",1,true) and not text:find("[Command Line]",1,true), "辅助缓冲区进入顶部标签栏：" .. text)
end
vim.defer_fn(guard(function()
  vim.o.columns, vim.o.lines = 120, 40
  local editor = a.nvim_get_current_win()
  local init = a.nvim_get_current_buf()
  local keymaps = vim.fn.bufadd("lua/config/keymaps.lua")
  vim.bo[keymaps].buflisted = true
  files_only()
  require("ui.pickers.goto_line").open()
  vim.defer_fn(guard(function()
    assert(vim.bo.filetype == "personal_goto_line" and not vim.bo.buflisted)
    files_only()
    a.nvim_input("<Esc>")
    vim.defer_fn(guard(function()
      panels.toggle("left")
      local side
      for _, w in ipairs(a.nvim_tabpage_list_wins(0)) do if vim.w[w].personal_panel_side == "left" then side = w end end
      a.nvim_set_current_win(assert(side))
      files_only()
      require("lualine.components.editor_buffers").switch(keymaps, 1, "l")
      assert(a.nvim_get_current_win() == editor and a.nvim_get_current_buf() == keymaps and panels.is_open("left"), "文件标签点击修改了辅助栏")
      require("lualine.components.editor_buffers").switch(init, 1, "l")
      assert(a.nvim_get_current_buf() == init)
      panels.toggle("left")
      -- 用户关闭了 q: 误触入口；原生命令窗口仍可从命令模式 Ctrl+F 打开。
      assert(vim.fn.maparg("q:", "n"):lower() == "<nop>" and vim.fn.maparg("q", "n"):lower() == "<nop>")
      a.nvim_input("q:")
      vim.defer_fn(guard(function()
        assert(vim.fn.getcmdwintype() == "" and vim.fn.mode() == "n", "q: 仍打开命令窗口")
        a.nvim_input(":<C-f>")
      vim.defer_fn(guard(function()
        assert(vim.fn.getcmdwintype() == ":", "原生命令历史窗口无法打开")
        files_only()
        a.nvim_input(":q<CR>")
        vim.defer_fn(guard(function()
          assert(vim.fn.getcmdwintype() == "", "无法退出命令历史窗口")
          a.nvim_set_current_win(editor)
          a.nvim_set_current_buf(a.nvim_create_buf(true, false))
          assert(tabline():find("[No Name]",1,true), "真实未命名文件应显示标签")
          print("真实文件标签、浮窗、侧栏、命令历史、新建缓冲区均通过")
          vim.cmd("qa!")
        end), 350)
      end), 400)
      end), 350)
    end), 350)
  end), 350)
end), 500)
vim.defer_fn(function() print("标签栏测试超时"); vim.cmd("cquit 1") end, 15000)
