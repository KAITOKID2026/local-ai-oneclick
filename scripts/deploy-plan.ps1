[CmdletBinding()]
param(
 [Parameter(Mandatory)][ValidateSet('classic','basalt','lmstudio','strata')][string]$Engine,
 [ValidateSet('docker','wsl','webui','search','langgraph','comfyui','embedding')][string[]]$Components = @('webui')
)
$ErrorActionPreference = 'Stop'
$profiles = @{basalt='services.json';lmstudio='services.lmstudio.json';strata='services.strata.json'}
$steps = @()
if ($Engine -eq 'classic') {
 $steps += [pscustomobject]@{component='classic';action='open-legacy-installer';status='available'}
} else {
 $plan = & (Join-Path $PSScriptRoot 'install-engine.ps1') -Engine $Engine
 $action = if ($plan.ready) { 'install-verified-engine' } else { 'open-upstream-source' }
 $status = if ($plan.ready) { 'available' } else { 'manual-install-required' }
 $steps += [pscustomobject]@{component=$Engine;action=$action;status=$status;source=$plan.source;version=$plan.version}
}
foreach ($component in ($Components | Select-Object -Unique)) {
 if ($component -eq 'docker') {
  $steps += [pscustomobject]@{component=$component;action='install-docker-desktop';status='available'}
 } elseif ($component -eq 'wsl') {
  $steps += [pscustomobject]@{component=$component;action='install-wsl';status='available'}
 } else {
  $steps += [pscustomobject]@{component=$component;action='configure';status='manual-setup-required'}
 }
}
[pscustomobject]@{
 mode='plan-only'
 engine=$Engine
 container_deployment=($Engine -eq 'classic')
 profile=$profiles[$Engine]
 automatic_ready=(@($steps | Where-Object { $_.status -ne 'available' }).Count -eq 0 -and $Engine -ne 'classic')
 steps=$steps
}
