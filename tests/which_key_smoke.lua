-- 打开普通 Lua 文件，模拟按下空格，再检查真实快捷键弹窗。
local function finish(ok, err)
  if not ok then print(err); vim.cmd("cquit 1")
  else print("空格 Leader 提示已显示全部中文快捷键"); vim.cmd("qa!") end
end

vim.defer_fn(function()
  local ok, err = pcall(function()
    assert(vim.wait(3000, function()
      return package.loaded["which-key.config"] and require("which-key.config").loaded
    end, 50), "which-key 未加载")
    assert(vim.bo.filetype == "lua", "应在普通文件中测试")
    assert(require("which-key.config").icons.mappings and MiniIcons, "Which-key 图标未接入")
    assert(vim.fn.maparg("<Space>e", "n"):lower() == "<cmd>edit .<cr>")
    assert(vim.fn.maparg("<Space>w", "n"):lower() == "<cmd>write<cr>")
    assert(vim.fn.maparg("<Space>q", "n"):lower() == "<cmd>quit<cr>")
    assert(not vim.tbl_isempty(vim.fn.maparg("<Space>", "n", false, true)), "空格触发键未注册")
    vim.api.nvim_input(" ")
  end)
  if not ok then finish(false, err); return end

  vim.defer_fn(function()
    local ok_popup, popup_err = pcall(function()
      local found = false
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.api.nvim_win_get_config(win).relative ~= "" then
          local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
          if text:find("浏览当前目录", 1, true)
            and text:find("保存文件", 1, true)
            and text:find("退出窗口", 1, true) then
            found = true
          end
        end
      end
      assert(found, "按空格后未显示包含三个中文键位的浮窗")
    end)
    vim.api.nvim_input(vim.api.nvim_replace_termcodes("<Esc>", true, false, true))
    vim.defer_fn(function() finish(ok_popup, popup_err) end, 100)
  end, 1600)
end, 300)