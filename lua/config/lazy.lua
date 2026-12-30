-- Plugin manager only. Add plugins as small Lua specs under lua/plugins.
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local output = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.notify("lazy.nvim installation failed: " .. output, vim.log.levels.ERROR)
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
  install = { colorscheme = { "habamax" } },
})
