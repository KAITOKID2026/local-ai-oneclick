[CmdletBinding(SupportsShouldProcess)]
param(
 [Parameter(Mandatory)][ValidateSet('basalt','lmstudio','strata')][string]$Engine,
 [string]$ManifestPath = (Join-Path $PSScriptRoot '..\config\installer-sources.json'),
 [string]$DownloadDirectory,
 [switch]$Install
)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath $ManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.schema_version -ne 1) { throw 'Unsupported installer manifest.' }
$entry = $manifest.engines.PSObject.Properties[$Engine].Value
if (-not $entry) { throw 'Missing engine entry.' }
$ready = $false
$uri = $null
if ($entry.url -and $entry.version -and $entry.sha256 -match '^[a-fA-F0-9]{64}$' -and $entry.signer) {
 if ([uri]::TryCreate([string]$entry.url,[UriKind]::Absolute,[ref]$uri)) {
  $ready = ($uri.Scheme -eq 'https' -and -not $uri.UserInfo -and [IO.Path]::GetExtension($uri.AbsolutePath) -in @('.exe','.msi'))
 }
}
if (-not $Install) {
 [pscustomobject]@{engine=$Engine;ready=$ready;source=$entry.source;version=$entry.version;mode='plan-only'}
 return
}
if (-not $ready) { throw 'Verified upstream installer metadata is incomplete; automatic installation disabled.' }
if (-not $DownloadDirectory -or -not (Test-Path -LiteralPath $DownloadDirectory -PathType Container)) { throw 'Choose an existing download directory.' }
$filename = [IO.Path]::GetFileName($uri.AbsolutePath)
if ($filename -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]*\.(exe|msi)$') { throw 'Unsupported installer filename.' }
$destination = Join-Path $DownloadDirectory $filename
if ($PSCmdlet.ShouldProcess($destination,"Install verified $Engine $($entry.version)")) {
 & (Join-Path $PSScriptRoot 'install-from-source.ps1') -Engine $Engine -Uri $uri -Destination $destination -ExpectedSha256 $entry.sha256 -ExpectedSigner $entry.signer
}
