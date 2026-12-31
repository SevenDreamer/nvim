#Requires -Version 7.0
# 可选安装：固定 Windows x64 的便携 Node、Codex ACP 与官方 Codex CLI。
# 不修改全局 PATH，不接触现有 Codex 账号。安装物全部放到 Neovim 数据目录。
param([string]$DataRoot = (Join-Path $env:LOCALAPPDATA 'nvim-data'))
$ErrorActionPreference = 'Stop'
if ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
  throw '本脚本仅适用于 Windows x64。其他平台请使用 npm 安装，并在 Neovim 配置启动命令。'
}

$tools = Join-Path $DataRoot 'tools'
New-Item -ItemType Directory -Path $tools -Force | Out-Null
$nodeRoot = Join-Path $tools 'node-v24.22.3-win-x64'
$node = Join-Path $nodeRoot 'node.exe'
$npm = Join-Path $nodeRoot 'npm.cmd'
if (-not (Test-Path -LiteralPath $npm) -or -not (Test-Path -LiteralPath $node)) {
  if (Test-Path -LiteralPath $nodeRoot) { throw "发现不完整的 Node 目录：$nodeRoot。请先检查，不自动覆盖。" }
  $archive = Join-Path $env:TEMP ('nvim-node-24.22.3-' + [guid]::NewGuid() + '.zip')
  try {
    & curl.exe -fLsS --retry 2 'https://nodejs.org/dist/v24.22.3/node-v24.22.3-win-x64.zip' -o $archive
    if ($LASTEXITCODE -ne 0) { throw 'Node 下载失败' }
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash.ToLower() -ne 'e612af99f626ab415ea225af6bce5c971feb448cb5cae250bb1c3fa50c5f7d9f') {
      throw 'Node SHA-256 校验失败'
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $tools
  } finally {
    if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
  }
}
if ((& $node --version) -ne 'v24.22.3') { throw 'Node 版本不符' }

$acpRoot = Join-Path $tools 'codex-acp-2.18.0'
New-Item -ItemType Directory -Path $acpRoot -Force | Out-Null
$lockPath = Join-Path $acpRoot 'package-lock.json'
$entry = Join-Path $acpRoot 'node_modules\@agentclientprotocol\codex-acp\dist\index.js'
$cli = Join-Path $acpRoot 'node_modules\@openai\codex\bin\codex.js'
if (-not (Test-Path -LiteralPath $entry) -or -not (Test-Path -LiteralPath $cli) -or -not (Test-Path -LiteralPath $lockPath)) {
  & $npm install --prefix $acpRoot --save-exact --no-audit --no-fund '@agentclientprotocol/codex-acp@2.18.0' '@openai/codex@0.180.0'
  if ($LASTEXITCODE -ne 0) { throw 'Codex ACP 安装失败' }
}
# npm 本身检查下载完整性；再次比对锁文件中的官方发布包元数据。
$lock = Get-Content -LiteralPath $lockPath -Raw | ConvertFrom-Json -AsHashtable
$acp = $lock.packages['node_modules/@agentclientprotocol/codex-acp']
$codex = $lock.packages['node_modules/@openai/codex']
if ($acp.version -ne '2.18.0' -or $acp.integrity -ne 'sha512-OXeyd7mG8ZOIGGiW+ZwoW6G6Exm1VC/+UH9gVGKa/PwH50fY4e3zTCccPgpFhYVDs1CbfC7cJIQTdE+M0FyPNg==') {
  throw 'ACP 发布包校验信息不符'
}
if ($codex.version -ne '0.180.0' -or $codex.integrity -ne 'sha512-zzTQhaseqFwVMeOSQmZEsNfdB/WfNwntpu2AQ9LBpolgdCPJswsdPSbjqT4e4jzrUjM/bcNyCtzoVEfk3UUNXA==') {
  throw 'Codex 发布包校验信息不符'
}
& $node $entry --version
if ($LASTEXITCODE -ne 0) { throw 'ACP 启动校验失败' }
& $node $cli --version
if ($LASTEXITCODE -ne 0) { throw 'Codex 启动校验失败' }
Write-Output '安装已就绪。Neovim 内运行 :AICodexLogin 登录，然后 :AIWorkspace。'
