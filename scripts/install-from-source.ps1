[CmdletBinding(SupportsShouldProcess)]
param(
 [Parameter(Mandatory)][ValidateSet('basalt','lmstudio','strata')][string]$Engine,
 [Parameter(Mandatory)][uri]$Uri,
 [Parameter(Mandatory)][string]$Destination,
 [Parameter(Mandatory)][ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedSha256,
 [Parameter(Mandatory)][string]$ExpectedSigner
)
$ErrorActionPreference = 'Stop'
if ([IO.Path]::GetExtension($Destination) -notin @('.exe','.msi')) { throw 'Installer destination must end in EXE or MSI.' }
if (-not $PSCmdlet.ShouldProcess($Destination,"Download, verify and run $Engine installer")) { return }
$download = & (Join-Path $PSScriptRoot 'download-verified.ps1') -Uri $Uri -Destination $Destination -ExpectedSha256 $ExpectedSha256
& (Join-Path $PSScriptRoot 'install-native.ps1') -Engine $Engine -InstallerPath $download.path -ExpectedSha256 $ExpectedSha256 -ExpectedSigner $ExpectedSigner -Install
