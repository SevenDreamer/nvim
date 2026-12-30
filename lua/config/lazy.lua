-- 仅负责插件管理；新增插件在 lua/plugins 下按功能拆分。
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local output = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.notify("lazy.nvim 安装失败：" .. output, vim.log.levels.ERROR)
    return
  end
end
vim.opt.rtp:prepend(lazypath)
require("lazy").setup({
  spec = {{ import = "plugins" }},
  checker = { enabled = false },
  change_detection = { notify = false },
  local_spec = false,
  rocks = { enabled = false },
  install = { colorscheme = { "catppuccin-mocha", "habamax" } },
})
