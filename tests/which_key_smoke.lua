-- 实际按空格验证现代提示窗、默认延迟、图标、帮助与自适应列数。
local api = vim.api
local widths = { { 120, 3 }, { 48, 2 }, { 34, 1 } }
local labels = { "资源管理器", "保存文件", "退出窗口", "面板", "跳转", "测试甲" }

local function finish(ok, err)
  if not ok then print(err); vim.cmd("cquit 1")
  else print("Which-key：中文快捷键、空格图标、额外帮助和宽/中/窄屏自适应列数通过"); vim.cmd("qa!") end
end

local function check_popup(columns, expected)
  local found, help, actual = false, false, 0
  for _, win in ipairs(api.nvim_list_wins()) do
    local cfg = api.nvim_win_get_config(win)
    if cfg.relative ~= "" then
      local lines = api.nvim_buf_get_lines(api.nvim_win_get_buf(win), 0, -1, false)
      local text = table.concat(lines, "\n")
      if text:find("close", 1, true) then help = true end
      if text:find("资源管理器", 1, true) and text:find("保存文件", 1, true) and text:find("退出窗口", 1, true) then
        found = true
        for _, label in ipairs(labels) do assert(text:find(label, 1, true), "标签丢失：" .. label) end
        assert(text:find("", 1, true), "面板分组缺少总布局图标")
        assert(vim.inspect(cfg.title):find("󱁐", 1, true), "标题缺少空格键图标")
        assert(cfg.border and #cfg.border == 8, "提示窗口缺少圆角边框")
        assert(cfg.width + 2 <= columns, "提示窗口溢出")
        for _, line in ipairs(lines) do
          local n = 0
          for _, label in ipairs(labels) do if line:find(label, 1, true) then n = n + 1 end end
          actual = math.max(actual, n)
        end
      end
    end
  end
  assert(found, "按空格后未显示中文快捷键")
  assert(help, "底部关闭帮助未显示")
  assert(actual == expected, ("宽度 %d 实际 %d 列，期望 %d"):format(columns, actual, expected))
  print(("Which-key %d 列宽：%d 列"):format(columns, actual))
end

-- 真实按键检查：局部动作、开关图标与编辑区全局菜单随焦点和状态变化。
local function contextual()
  vim.o.columns, vim.o.lines = 120, 40
  local editor = api.nvim_get_current_win()
  local function later(ms, fn)
    vim.defer_fn(function()
      local ok, err = xpcall(fn, debug.traceback)
      if not ok then finish(false, err) end
    end, ms)
  end
  local function menu()
    for _, win in ipairs(api.nvim_list_wins()) do
      if api.nvim_win_get_config(win).relative ~= "" then
        local text = table.concat(api.nvim_buf_get_lines(api.nvim_win_get_buf(win), 0, -1, false), "\n")
        if text:find("面板", 1, true) and text:find("资源管理器", 1, true) then return text end
      end
    end
    error("未显示 Which-key 菜单")
  end
  local function close_menu() api.nvim_input(vim.keycode("<Esc>")) end
  local function resize_menu(done)
    local view = require("which-key.view")
    local win = assert(view.view.win)
    local sizes = { {120,3}, {85,3}, {70,3}, {60,2}, {48,2}, {34,1}, {120,3} }
    local function step(i)
      local size = sizes[i]
      if not size then return done() end
      vim.o.columns = size[1]
      later(400, function()
        assert(view.valid() and view.view.win == win, "缩放时快捷键弹窗被关闭或重建")
        local cfg = api.nvim_win_get_config(win)
        assert(cfg.width + 2 <= size[1], "缩放后弹窗超出窗口")
        local count = 0
        for _, line in ipairs(api.nvim_buf_get_lines(view.view.buf, 0, -1, false)) do
          local _, n = line:gsub("→", "")
          count = math.max(count, n)
        end
        assert(count == size[2], ("实时布局 %d 字符宽度：实际 %d 列，预期 %d 列"):format(size[1], count, size[2]))
        print(("实时布局 %d 字符宽度：%d 列"):format(size[1], count))
        step(i + 1)
      end)
    end
    step(1)
  end
  api.nvim_input(" e")
  later(650, function()
    local p = assert(require("ui.workspace.explorer").current(), "Space e 未打开资源管理器")
    assert(api.nvim_get_current_win() == p.list.win.win, "Space e 未聚焦文件树")
    api.nvim_input(" ")
    later(900, function()
      local text = menu()
      for _, label in ipairs({ "新建文件/目录", "重命名", "粘贴文件", "搜索目录内容", "关闭资源管理器",
        "󰔡 切换隐藏文件", "󰔡 切换忽略文件" }) do
        assert(text:find(label, 1, true), "局部动作或默认图标丢失：" .. label)
      end
      assert(vim.fn.maparg("<Space>a", "n", false, true).buffer == 1, "文件树键位不得全局注册")
      resize_menu(function()
        close_menu()
        later(180, function()
          api.nvim_input(" H")
          later(300, function()
            assert(p.opts.hidden == false and p.opts.ignored == true)
            api.nvim_input(" I")
            later(300, function()
              assert(p.opts.ignored == false)
              api.nvim_input(" ")
              later(900, function()
                text = menu()
                assert(text:find("󰔢 切换隐藏文件", 1, true) and text:find("󰔢 切换忽略文件", 1, true), "关闭状态图标不符")
                close_menu()
                later(220, function()
                  api.nvim_set_current_win(editor)
                  assert(vim.fn.maparg("<Space>r", "n") == "", "局部键泄漏至编辑区")
                  api.nvim_input(" ")
                  later(900, function()
                    text = menu()
                    assert(text:find("保存文件", 1, true) and not text:find("重命名", 1, true)
                      and not text:find("粘贴文件", 1, true) and not text:find("切换隐藏文件", 1, true)
                      and not text:find("切换忽略文件", 1, true), "编辑区菜单泄漏文件树键位")
                    close_menu()
                    print("当前工具局部键位、隐藏/忽略开关双状态图标及全局菜单恢复通过")
                    finish(true)
                  end)
                end)
              end)
            end)
          end)
        end)
      end)
    end)
  end)
end

local function run(index)
  local size = widths[index]
  if not size then vim.keymap.del("n", "<leader>a"); contextual(); return end
  vim.o.columns, vim.o.lines = size[1], 30
  api.nvim_input(" ")
  vim.defer_fn(function()
    local ok, err = pcall(check_popup, size[1], size[2])
    api.nvim_input(vim.keycode("<Esc>"))
    if not ok then finish(false, err); return end
    vim.defer_fn(function() run(index + 1) end, 130)
  end, 900)
end

vim.defer_fn(function()
  local ok, err = pcall(function()
    local config = require("which-key.config")
    assert(vim.wait(3000, function() return config.loaded end, 50), "which-key 未加载")
    assert(vim.bo.filetype == "lua", "应在普通文件中测试")
    assert(config.icons.mappings and MiniIcons, "Which-key 图标未接入")
    assert(config.options.preset == "modern" and type(config.delay) == "function", "未使用 Modern 或默认延迟")
    assert(config.delay({ keys = " ", mode = "n" }) == 200 and config.delay({ plugin = "test" }) == 0, "默认延迟不符")
    assert(config.icons.keys.Space == "󱁐 " and config.show_help and config.show_keys, "空格图标或额外提示配置不符")
    assert(vim.fn.maparg("<Space>e", "n", false, true).desc == "资源管理器")
    assert(vim.fn.maparg("<Space>w", "n"):lower() == "<cmd>write<cr>")
    assert(vim.fn.maparg("<Space>q", "n"):lower() == "<cmd>quit<cr>")
    -- 仅在测试进程添加一个模拟快捷键，与两个分组一起验证三列规则。
    vim.keymap.set("n", "<leader>a", function() end, { desc = "测试甲" })
    assert(vim.fn.maparg("<Space>gl", "n", false, true).desc == "跳转到行")
    assert(vim.fn.maparg("<Space>pl", "n", false, true).desc == "左侧边栏")
  end)
  if not ok then finish(false, err); return end
  vim.defer_fn(function() run(1) end, 100)
end, 300)
