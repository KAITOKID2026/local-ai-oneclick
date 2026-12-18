[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\services.json'),
    [string]$BackupRoot = (Join-Path $PSScriptRoot '..\backups')
)
$ErrorActionPreference = 'Stop'
$source = Get-Item -LiteralPath $ConfigPath
if ($source.PSIsContainer) { throw 'Expected a configuration file.' }
$config = Get-Content -LiteralPath $source.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
if ($config.schema_version -ne 1) { throw 'Unsupported configuration schema.' }
$name = 'services-{0}-{1}.json' -f (Get-Date -Format 'yyyyMMdd-HHmmss'),([guid]::NewGuid().ToString('N'))
$target = Join-Path $BackupRoot $name
if ($PSCmdlet.ShouldProcess($target,'Create configuration backup')) {
    $null = New-Item -ItemType Directory -Path $BackupRoot -Force
    Copy-Item -LiteralPath $source.FullName -Destination $target -ErrorAction Stop
    $hash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    [pscustomobject]@{ backup=$target; sha256=$hash }
}
