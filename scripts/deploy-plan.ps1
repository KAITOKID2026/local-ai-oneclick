[CmdletBinding()]
param(
 [Parameter(Mandatory)][ValidateSet('classic','basalt','lmstudio','strata')][string]$Engine,
 [ValidateSet('webui','search','langgraph','comfyui','embedding')][string[]]$Components = @('webui')
)
$ErrorActionPreference = 'Stop'
$profiles = @{basalt='services.json';lmstudio='services.lmstudio.json';strata='services.strata.json'}
$steps = @()
if ($Engine -eq 'classic') {
 $steps += [pscustomobject]@{component='classic';action='open-legacy-installer';status='available'}
} else {
 $plan = & (Join-Path $PSScriptRoot 'install-native.ps1') -Engine $Engine
 $steps += [pscustomobject]@{component=$Engine;action='open-upstream-source';status='manual-install-required';source=$plan.source}
}
foreach ($component in ($Components | Select-Object -Unique)) {
 $steps += [pscustomobject]@{component=$component;action='configure';status='manual-setup-required'}
}
[pscustomobject]@{
 mode='plan-only'
 engine=$Engine
 container_deployment=($Engine -eq 'classic')
 profile=$profiles[$Engine]
 steps=$steps
}
