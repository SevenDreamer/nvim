-- 使用 nvim --headless -u NONE -l tests/pokemon_install.lua 执行无网络测试。
-- 设置 NVIM_POKEMON_TEST_DOWNLOAD=1 可在独立临时目录中验证实际下载安装。
vim.opt.rtp:prepend(vim.fn.getcwd())
local installer = require("config.pokemon_install")
local cases = {
  { "Windows_NT", "x86_64", "windows_amd64.zip" },
  { "Windows_NT", "ARM64", "windows_arm64.zip" },
  { "Windows_NT", "i686", "windows_386.zip" },
  { "Darwin", "arm64", "darwin_arm64.tar.gz" },
  { "Darwin", "x86_64", "darwin_amd64.tar.gz" },
  { "Linux", "aarch64", "linux_arm64.tar.gz" },
  { "Linux", "x86_64", "linux_amd64.tar.gz" },
  { "Linux", "i686", "linux_386.tar.gz" },
}
-- 直接与官方校验清单对照，防止固定哈希录入错误。
local manifest = {}
for _, line in ipairs(vim.fn.readfile("tests/fixtures/pokemon-checksums-v0.3.1.txt")) do
  local checksum, filename = line:match("^(%x+)%s+(.+)$")
  if checksum and filename then manifest[filename] = checksum end
end
for _, c in ipairs(cases) do
  local asset = assert(installer.asset(c[1], c[2]))
  assert(asset.filename:sub(-#c[3]) == c[3])
  assert(#asset.sha256 == 64 and asset.sha256:match("^%x+$"))
  assert(asset.sha256 == manifest[asset.filename], "官方清单校验值不一致：" .. asset.filename)
  assert(asset.url:match("^https://github%.com/scottmckendry/pokemon%-go%-colorscripts/releases/download/v0%.3%.1/"))
end
assert(installer.asset("FreeBSD", "amd64") == nil)
assert(installer.asset("Linux", "riscv64") == nil)
local hash = assert(installer.asset("Windows_NT", "AMD64")).sha256
assert(installer.hash_matches("SHA256\r\n" .. hash:upper() .. "\r\nOK", hash))
assert(installer.hash_matches(hash .. "  example.zip\n", hash))
assert(not installer.hash_matches(string.rep("0", 64) .. "  example.zip", hash))
assert(not installer.hash_matches("abc" .. hash .. "xyz", hash))
print("平台映射与校验测试通过")

if vim.env.NVIM_POKEMON_TEST_DOWNLOAD == "1" then
  local isolated = assert(vim.uv.fs_mkdtemp(vim.fn.tempname() .. "-pokemon-XXXXXX"))
  vim.env.XDG_DATA_HOME = isolated
  local root = vim.fn.stdpath("data") .. "/tools"
  assert(vim.fs.normalize(root):find(vim.fs.normalize(isolated), 1, true) == 1, "数据目录隔离失败")
  assert(vim.fn.exepath("pokemon-go-colorscripts") == "", "测试要求 PATH 中没有预装工具")
  vim.g.pokemon_auto_install = false
  assert(installer.resolve() == nil and not vim.uv.fs_stat(root), "禁用自动安装未生效")
  vim.g.pokemon_auto_install = true
  local updated, failure = false, nil
  local original_notify = vim.notify
  vim.notify = function(message, level, opts)
    if level == vim.log.levels.WARN then failure = message end
    original_notify(message, level, opts)
  end
  vim.api.nvim_create_autocmd("User", {
    pattern = "SnacksDashboardUpdate",
    callback = function() updated = true end,
  })
  assert(installer.resolve() == nil, "首次启动必须异步返回")
  assert(installer.resolve() == nil, "安装中应继续显示普通首页")
  assert(vim.wait(430000, function() return updated or failure ~= nil end, 100), "下载安装或首页刷新超时")
  vim.notify = original_notify
  assert(updated, failure or "首页刷新失败")
  local path = assert(installer.resolve())
  assert(path == installer.path(root))
  assert(vim.fn.executable(path) == 1)
  local result = vim.system({ path, "-n", "pikachu", "--no-title" }, { text = true, timeout = 3000 }):wait()
  assert(result.code == 0 and result.stdout:find("\27[", 1, true), "图案输出无颜色")
  local already = false
  installer.install(root, function(p) already = p == path end)
  assert(already, "重复启动不应重新下载")
  -- Windows 防病毒扫描可能短暂占用刚执行过的文件，等待释放再清理。
  assert(vim.wait(10000, function() return vim.uv.fs_unlink(path) ~= nil end, 100), "测试文件仍被占用")
  assert(vim.uv.fs_rmdir(vim.fs.dirname(path)))
  assert(vim.uv.fs_rmdir(root))
  pcall(vim.uv.fs_rmdir, vim.fs.dirname(root))
  pcall(vim.uv.fs_rmdir, isolated)
  print("独立数据目录自动安装、禁用选项、首页刷新事件、彩色图案及重复安装测试通过")
end