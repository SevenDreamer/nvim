-- 在普通文件中校验实际状态栏内容，而不是仅检查插件加载。
vim.defer_fn(function()
  local ok, err = pcall(function()
    vim.o.columns, vim.o.lines = 120, 35
    local lualine = require("lualine")
    lualine.refresh({ place = { "statusline" }, force = true })
    assert(vim.wait(2000, function() return vim.wo.statusline:find("lualine", 1, true) ~= nil end, 50),
      "状态栏未加载")
    local line = vim.api.nvim_eval_statusline(vim.wo.statusline, {
      winid = vim.api.nvim_get_current_win(), maxwidth = 120,
    }).str
    print("状态栏：" .. line)
    assert(line:find("Normal", 1, true), "模式名称未使用英文首字母大写")
    local fmt = lualine.get_config().sections.lualine_a[1].fmt
    assert(fmt("INSERT") == "Insert" and fmt("VISUAL") == "Visual" and fmt("V-LINE") == "V-Line")
    assert(line:find("init.lua", 1, true), "文件名未显示")
    assert(line:find("lua", 1, true), "文件类型未显示")
    assert(line:find("1:") or line:match("%d+:%d+"), "光标位置未显示")
    assert(not lualine.get_config().options.icons_enabled, "不应开启图标依赖")
    assert(vim.tbl_contains(lualine.get_config().options.disabled_filetypes.statusline, "snacks_dashboard"),
      "首页状态栏应禁用")
    print("Lualine 状态栏渲染通过")
  end)
  if not ok then print(err); vim.cmd("cquit 1") else vim.cmd("qa!") end
end, 500)