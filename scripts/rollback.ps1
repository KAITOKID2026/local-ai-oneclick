[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$BackupPath,[string]$ConfigPath=(Join-Path $PSScriptRoot '..\config\services.json'))
$ErrorActionPreference='Stop'
$source=Get-Item -LiteralPath $BackupPath
$target=Get-Item -LiteralPath $ConfigPath
if ($source.PSIsContainer -or $target.PSIsContainer -or $source.FullName -eq $target.FullName) { throw 'Invalid backup or target.' }
$cfg=Get-Content -LiteralPath $source.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
$current=Get-Content -LiteralPath $target.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
if ($cfg.schema_version -ne 1 -or $null -eq $cfg.services) { throw 'Invalid backup schema.' }
if ((@($cfg.services.PSObject.Properties.Name | Sort-Object) -join ',') -ne (@($current.services.PSObject.Properties.Name | Sort-Object) -join ',')) { throw 'Backup belongs to a different service profile.' }
if ($PSCmdlet.ShouldProcess($target.FullName,'Restore configuration with previous version backup')) {
    $temp=$target.FullName+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    $previous=$target.FullName+'.'+[guid]::NewGuid().ToString('N')+'.bak'
    try {
        Copy-Item -LiteralPath $source.FullName -Destination $temp
        [System.IO.File]::Replace($temp,$target.FullName,$previous)
        [pscustomobject]@{ restored=$target.FullName; previous=$previous }
    } finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
}
