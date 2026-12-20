# run-deploy.ps1 - 经典版一键部署子进程（由 launcher.ps1 以提升权限启动）
# 作用：跑 core.ps1 的 Invoke-Deploy，把每一行日志写入 -LogFile 供启动器实时读取，
#       结束后写 __DEPLOY_DONE__ ok|fail 标记。日志用无 BOM UTF-8，避免启动器解析出乱码。
param(
  [Parameter(Mandatory = $true)][string]$LogFile,
  [switch]$AllowModelPull,
  [switch]$AllowImagePull,
  [switch]$ForceConfig,
  [switch]$InstallWeChat,
  [string]$DeepSeekKey = ''
)
$ErrorActionPreference = 'Stop'
$script:DeployLogFile = $LogFile
$script:DeployEnc = New-Object System.Text.UTF8Encoding ($false)

function Write-DeployLog {
  param([string]$Message, [string]$Level = 'info')
  $line = '[' + (Get-Date -Format 'HH:mm:ss') + '][' + $Level + '] ' + $Message
  try { [IO.File]::AppendAllText($script:DeployLogFile, $line + [Environment]::NewLine, $script:DeployEnc) } catch {}
  try { Write-Host $line } catch {}
}

try {
  . (Join-Path $PSScriptRoot '..\core.ps1')
  Set-LogSink ({ param($m, $lvl) Write-DeployLog $m $lvl }.GetNewClosure())
  Write-DeployLog ('部署开始。日志文件：' + $LogFile) 'head'
  $ok = $false
  try {
    $ok = Invoke-Deploy -AllowModelPull:$AllowModelPull -AllowImagePull:$AllowImagePull -ForceConfig:$ForceConfig -InstallWeChat:$InstallWeChat -DeepSeekKey $DeepSeekKey
  } catch {
    Write-DeployLog ('部署过程出错: ' + $_.Exception.Message) 'err'
    $ok = $false
  }
  if ($ok) { Write-DeployLog '__DEPLOY_DONE__ ok' 'head' }
  else { Write-DeployLog '__DEPLOY_DONE__ fail' 'err' }
} catch {
  Write-DeployLog ('部署进程启动失败: ' + $_.Exception.Message) 'err'
  Write-DeployLog '__DEPLOY_DONE__ fail' 'err'
}