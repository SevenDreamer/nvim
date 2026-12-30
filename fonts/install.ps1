# 用户级安装，校验版本及哈希；重复运行不会重复下载。
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$state = Join-Path $env:LOCALAPPDATA 'SevenDreamer\MapleMono'
$marker = Join-Path $state 'manifest.json'
$registry = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
$hash = (Get-FileHash (Join-Path $PSScriptRoot 'maple-mono.json')).Hash.ToLower()
$tag = 'maple-v7.9-' + $hash.Substring(0,16)
function Get-FontRegName($name) { [IO.Path]::GetFileNameWithoutExtension($name) + ' (TrueType)' }
function Test-Installed($m) {
  if ($m.config_sha256 -ne $hash -or @($m.fonts.PSObject.Properties).Count -ne 16) { return $false }
  foreach ($p in $m.fonts.PSObject.Properties) {
    if ($p.Name -notmatch '^MapleMono-NF-CN-[A-Za-z]+\.ttf$') { return $false }
    $dest = Join-Path $root $p.Name
    if (-not (Test-Path -LiteralPath $dest) -or (Get-FileHash -LiteralPath $dest).Hash.ToLower() -ne $p.Value) { return $false }
    if ((Get-ItemPropertyValue -Path $registry -Name (Get-FontRegName $p.Name) -ErrorAction SilentlyContinue) -ne $dest) { return $false }
  }
  return $true
}
if (Test-Path -LiteralPath $marker) {
  $old = Get-Content -Raw -LiteralPath $marker | ConvertFrom-Json
  if (Test-Installed $old) { Write-Host "字体已安装：$tag"; return }
  if ($old.config_sha256 -ne $hash) { throw '已安装其他自定义配置版本，请先卸载旧字体。' }
}
$stage = Join-Path ([IO.Path]::GetTempPath()) ('maple-font-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $stage | Out-Null
try {
  $base = "https://github.com/SevenDreamer/nvim/releases/download/$tag"
  foreach ($file in @('SHA256SUMS','MapleMono-NF-CN.zip')) {
    & curl.exe --fail --location --retry 2 --max-time 600 --output (Join-Path $stage $file) "$base/$file"
    if ($LASTEXITCODE -ne 0) { throw "字体下载失败或尚未发布：$tag" }
  }
  $zip = Join-Path $stage 'MapleMono-NF-CN.zip'
  $sum = (Get-Content -Raw (Join-Path $stage 'SHA256SUMS')).Trim()
  if ($sum -notmatch '^([a-fA-F0-9]{64})  MapleMono-NF-CN\.zip$') { throw '校验文件格式不符' }
  if ((Get-FileHash $zip).Hash.ToLower() -ne $Matches[1].ToLower()) { throw '字体包校验失败' }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $archive = [IO.Compression.ZipFile]::OpenRead($zip)
  try {
    foreach ($entry in $archive.Entries) {
      if ($entry.FullName -notmatch '^(MapleMono-NF-CN-[A-Za-z]+\.ttf|LICENSE\.txt|AUTHORS\.txt|config\.json|build-config\.json|manifest\.json|fonts\.sha256)$') { throw '不允许的压缩包文件' }
    }
  } finally { $archive.Dispose() }
  $files = Join-Path $stage 'files'
  Expand-Archive -LiteralPath $zip -DestinationPath $files
  $m = Get-Content -Raw (Join-Path $files 'manifest.json') | ConvertFrom-Json
  if ($m.config_sha256 -ne $hash -or @($m.fonts.PSObject.Properties).Count -ne 16 -or (Get-FileHash (Join-Path $files 'config.json')).Hash.ToLower() -ne $hash) { throw '版本或字体数量不符' }
  foreach ($p in $m.fonts.PSObject.Properties) {
    if ($p.Name -notmatch '^MapleMono-NF-CN-[A-Za-z]+\.ttf$') { throw '字体文件名异常' }
    $src = Join-Path $files $p.Name
    $dest = Join-Path $root $p.Name
    if ((Get-FileHash $src).Hash.ToLower() -ne $p.Value) { throw "字体校验失败：$($p.Name)" }
    if ((Test-Path -LiteralPath $dest) -and (Get-FileHash $dest).Hash.ToLower() -ne $p.Value) { throw "存在不同版本，不覆盖：$dest" }
  }
  New-Item -ItemType Directory -Force -Path $root,$state | Out-Null
  New-Item -Path $registry -Force | Out-Null
  Add-Type -Name MapleFontNative -Namespace SevenDreamer -MemberDefinition '[System.Runtime.InteropServices.DllImport("gdi32.dll", CharSet=System.Runtime.InteropServices.CharSet.Unicode)] public static extern int AddFontResourceEx(string file, uint flags, System.IntPtr reserved);'
  foreach ($p in $m.fonts.PSObject.Properties) {
    $dest = Join-Path $root $p.Name
    if (-not (Test-Path -LiteralPath $dest)) { Copy-Item -LiteralPath (Join-Path $files $p.Name) -Destination $dest }
    if ([SevenDreamer.MapleFontNative]::AddFontResourceEx($dest,0,[IntPtr]::Zero) -lt 1) { throw "无法加载字体：$($p.Name)" }
    New-ItemProperty -Path $registry -Name (Get-FontRegName $p.Name) -Value $dest -PropertyType String -Force | Out-Null
  }
  Copy-Item -LiteralPath (Join-Path $files 'LICENSE.txt'),(Join-Path $files 'AUTHORS.txt'),(Join-Path $files 'manifest.json') -Destination $state -Force
  if (-not (Test-Installed $m)) { throw '安装后校验失败' }
  Write-Host '已安装 Maple Mono NF CN。请重新打开终端。'
} finally {
  $abs = [IO.Path]::GetFullPath($stage)
  $temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
  if ($abs.StartsWith($temp,[StringComparison]::OrdinalIgnoreCase) -and (Split-Path -Leaf $abs) -match '^maple-font-[0-9a-f]{32}$') { Remove-Item -LiteralPath $abs -Recurse -Force }
}
