-- 宝可梦工具独立安装器：只下载固定版本的官方发布包，安装前校验 SHA-256。
local M = {}
local uv = vim.uv
local version = "0.3.1"
local prefix = "pokemon-go-colorscripts-v" .. version
local release = "https://github.com/scottmckendry/pokemon-go-colorscripts/releases/download/v" .. version .. "/"

-- 来源：官方 v0.3.1 Release 的资产校验值。
local checksums = {
  windows = {
    amd64 = "ac2ec7e51977870651bc511bd12e98d0883d7b45a60f2efb43dc56a78cee5a09",
    arm64 = "1a563e30a0cabb32e1a6e9d3e8634b010e7c96a876e03fe586c228ba20856800",
    ["386"] = "ee029344dbb1f51d39426e764c6db449028fac59a41fc2de3f40c063e75babfe",
  },
  darwin = {
    amd64 = "f88871117cfbf967adeeb046793de161bee5588c6bd7eba6d2ceadcbb6d833fe",
    arm64 = "d1b4d35d33590854aa01f0b2ea5da6bee7b1676fdfe4a1b1e997e433e8635dc0",
  },
  linux = {
    amd64 = "0b8934ed246144c56c23b90be95e6f5db7cfe3ed0b04b62ccfae79829f2fbeb4",
    arm64 = "1d860698a7dd0a4dfd7f7a22a4fb8954f6709cddede45fccacccc0dd3ce72642",
    ["386"] = "b62244458a18978676d426265b90b9ba244fe885946e9d57994563a92f05ea4f",
  },
}

-- 不猜测未知平台；不支持的设备仍可正常打开首页。
function M.asset(sysname, machine)
  local os = ({ windows_nt = "windows", windows = "windows", darwin = "darwin", linux = "linux" })[sysname:lower()]
  local arch = ({
    x86_64 = "amd64", amd64 = "amd64", x64 = "amd64",
    aarch64 = "arm64", arm64 = "arm64",
    i386 = "386", i686 = "386", x86 = "386",
  })[machine:lower()]
  local hash = os and checksums[os][arch]
  if not hash then return nil end
  local filename = "pokemon-go-colorscripts_" .. version .. "_" .. os .. "_" .. arch
    .. (os == "windows" and ".zip" or ".tar.gz")
  return {
    os = os,
    arch = arch,
    filename = filename,
    url = release .. filename,
    sha256 = hash,
    binary = "pokemon-go-colorscripts" .. (os == "windows" and ".exe" or ""),
  }
end

function M.current_asset()
  local uname = uv.os_uname()
  return M.asset(uname.sysname, uname.machine)
end

function M.path(root, asset)
  asset = asset or M.current_asset()
  if not asset then return nil end
  return root .. "/" .. prefix .. "/" .. asset.binary
end

function M.hash_matches(output, expected)
  for line in output:gmatch("[^\r\n]+") do
    local token = line:match("^%s*(%x+)%s*$") or line:match("^%s*(%x+)%s+")
    if token and #token == 64 and token:lower() == expected then return true end
  end
  return false
end

local function command(name)
  local path = vim.fn.exepath(name)
  return path ~= "" and path or nil
end

local function run(args, timeout, callback)
  local ok, err = pcall(vim.system, args, { text = true, timeout = timeout }, vim.schedule_wrap(callback))
  if not ok then vim.schedule(function() callback({ code = -1, stderr = tostring(err) }) end) end
end

-- root 只用于 Neovim 数据目录或测试使用的独立临时目录。
-- 下载和校验在后台执行，安装完成前不阻塞编辑器。
function M.install(root, callback)
  local asset = M.current_asset()
  if not asset then callback(nil, "该平台没有预编译版本"); return end
  local destination = M.path(root, asset)
  if vim.fn.executable(destination) == 1 then callback(destination); return end
  local curl = command(asset.os == "windows" and "curl.exe" or "curl")
  local tar = command(asset.os == "windows" and "tar.exe" or "tar")
  local hashcmd = asset.os == "windows" and command("certutil.exe") or nil
  local hash_args
  if asset.os == "windows" then
    if hashcmd then hash_args = { hashcmd, "-hashfile" } end
  else
    local sha = command("sha256sum")
    local shasum = command("shasum")
    if sha then hash_args = { sha }
    elseif shasum then hash_args = { shasum, "-a", "256" } end
  end
  if not curl or not tar or not hash_args then
    callback(nil, "缺少 curl、tar 或 SHA-256 校验工具")
    return
  end
  local made = pcall(vim.fn.mkdir, root, "p")
  if not made then callback(nil, "无法创建工具目录"); return end
  local staging = uv.fs_mkdtemp(root .. "/.pokemon-install-XXXXXX")
  if not staging then callback(nil, "无法创建临时目录"); return end
  local archive = staging .. "/" .. asset.filename
  local extracted = staging .. "/" .. asset.binary
  local function finish(path, message)
    -- 只清理本次安装创建的文件，不递归删除任何目录。
    pcall(uv.fs_unlink, archive)
    pcall(uv.fs_unlink, extracted)
    pcall(uv.fs_rmdir, staging)
    callback(path, message)
  end

  run({ curl, "--fail", "--silent", "--show-error", "--location", "--proto", "=https",
    "--proto-redir", "=https", "--connect-timeout", "15", "--max-time", "360",
    "--output", archive, asset.url }, 365000, function(download)
    if download.code ~= 0 then finish(nil, "下载失败"); return end
    local args = vim.list_extend(vim.deepcopy(hash_args), { archive })
    if asset.os == "windows" then table.insert(args, "SHA256") end
    run(args, 30000, function(hash)
      if hash.code ~= 0 or not M.hash_matches(hash.stdout or "", asset.sha256) then
        finish(nil, "SHA-256 校验失败，拒绝安装"); return
      end
      -- 只解包指定的可执行文件，其他内容不写入数据目录。
      run({ tar, "-xf", archive, "-C", staging, asset.binary }, 30000, function(unpack)
        if unpack.code ~= 0 or not uv.fs_stat(extracted) then finish(nil, "解包失败"); return end
        if asset.os ~= "windows" and not uv.fs_chmod(extracted, 493) then
          finish(nil, "无法设置执行权限"); return
        end
        if not pcall(vim.fn.mkdir, root .. "/" .. prefix, "p") then
          finish(nil, "无法创建安装目录"); return
        end
        if vim.fn.executable(destination) == 1 then finish(destination); return end
        if uv.fs_stat(destination) then finish(nil, "目标文件已存在，未覆盖"); return end
        if not uv.fs_rename(extracted, destination) then
          if vim.fn.executable(destination) == 1 then finish(destination); return end
          finish(nil, "无法保存可执行文件"); return
        end
        if vim.fn.executable(destination) ~= 1 then finish(nil, "安装文件不可执行"); return end
        finish(destination)
      end)
    end)
  end)
end

local attempted = false

-- 只在第一次打开首页且工具缺失时发起安装，失败后下次启动再尝试。
function M.resolve()
  local root = vim.fn.stdpath("data") .. "/tools"
  local path = M.path(root)
  if path and vim.fn.executable(path) == 1 then return path end
  local existing = command("pokemon-go-colorscripts")
  if existing then return existing end
  if not path or attempted or vim.g.pokemon_auto_install == false or vim.g.pokemon_auto_install == 0 then return nil end
  attempted = true
  M.install(root, function(installed, err)
    if installed then
      vim.api.nvim_exec_autocmds("User", { pattern = "SnacksDashboardUpdate", modeline = false })
    else
      vim.notify("宝可梦工具：" .. err .. "；不影响编辑，下次启动重试。", vim.log.levels.WARN)
    end
  end)
  return nil
end

return M