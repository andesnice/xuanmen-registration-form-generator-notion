$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path -Parent $PSScriptRoot) 'tmpl_auto_deploy_bootstrap.html'
$tokens = $null; $parseErrors = $null
[System.Management.Automation.Language.Parser]::ParseFile($source, [ref]$tokens, [ref]$parseErrors) | Out-Null
if ($parseErrors.Count) { throw "bootstrap PowerShell 語法錯誤：$($parseErrors[0])" }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('xuanmen-bootstrap-test-' + [guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  # PowerShell does not execute a .html template via dot sourcing; the zip writes it as .ps1.
  $scriptPath = Join-Path $tmp 'deployment-bootstrap.ps1'
  Copy-Item -LiteralPath $source -Destination $scriptPath
  . $scriptPath -ToolRoot $tmp
  # 空白環境必須在下載或部署選單前停止。
  function Get-CommandPath { param($Name) return '' }
  function Test-VersionCommand { param($File, $Pattern) return $false }
  function Install-PortableZip { throw 'Validate 模式不可下載' }
  $Validate = $true
  if ((Start-Bootstrap) -ne 1) { throw '空白工具環境必須停止' }
  # 假下載器只寫固定測試內容，不觸網；校驗成功與篡改都要驗到。
  function Invoke-WebRequest { param($Uri, $OutFile, [switch]$UseBasicParsing) [IO.File]::WriteAllText($OutFile, 'trusted fixture') }
  $hash = [BitConverter]::ToString(([Security.Cryptography.SHA256]::Create()).ComputeHash([Text.Encoding]::UTF8.GetBytes('trusted fixture'))).Replace('-', '')
  $archive = Join-Path $tmp 'fixture.zip'
  Get-VerifiedArchive 'https://nodejs.org/dist/v22.15.0/test.zip' $hash $archive
  if (-not (Test-Path -LiteralPath $archive)) { throw '正確 hash 下載應保留檔案' }
  Get-VerifiedArchive 'https://registry.npmjs.org/@google/clasp/-/clasp-3.3.0.tgz' $hash $archive
  if (-not (Test-Path -LiteralPath $archive)) { throw 'clasp 官方封裝也必須通過 hash 驗證' }
  $failed = $false
  try { Get-VerifiedArchive 'https://nodejs.org/dist/v22.15.0/test.zip' ('0' * 64) $archive } catch { $failed = $true }
  if (-not $failed -or (Test-Path -LiteralPath $archive)) { throw '錯誤 hash 必須停止並移除檔案' }
  $failed = $false
  try { Get-VerifiedArchive 'https://example.invalid/test.zip' $hash $archive } catch { $failed = $true }
  if (-not $failed) { throw '非官方來源必須被拒絕' }
  function Invoke-WebRequest { throw '模擬下載失敗' }
  $failed = $false
  try { Get-VerifiedArchive 'https://nodejs.org/dist/v22.15.0/test.zip' $hash $archive } catch { $failed = $true }
  if (-not $failed) { throw '下載失敗必須停止' }
  # 假工具偵測：三個相容工具皆存在時，Validate 不得觸發下載或 npm 安裝。
  $bin = Join-Path $tmp 'bin'
  New-Item -ItemType Directory -Path $bin | Out-Null
  [IO.File]::WriteAllText((Join-Path $bin 'npm.cmd'), '')
  function Get-CommandPath { param($Name) return (Join-Path $bin $Name) }
  function Test-VersionCommand { param($File, $Pattern) return $true }
  $result = Start-Bootstrap
  if ($result -ne 0) { throw '相容工具的偵測應成功' }
  Write-Host 'deployment bootstrap offline tests: OK'
} finally {
  $resolved = [IO.Path]::GetFullPath($tmp)
  if (-not $resolved.StartsWith([IO.Path]::GetFullPath([IO.Path]::GetTempPath()), [StringComparison]::OrdinalIgnoreCase)) { throw '測試清理路徑超出暫存目錄' }
  Remove-Item -LiteralPath $tmp -Recurse -Force
}
