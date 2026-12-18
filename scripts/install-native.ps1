[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][ValidateSet('basalt','lmstudio','strata')][string]$Engine,
    [string]$InstallerPath,
    [ValidatePattern('^[a-fA-F0-9]{64}$')][string]$ExpectedSha256,
    [string]$ExpectedSigner,
    [switch]$Install
)
$ErrorActionPreference = 'Stop'
$sources = @{
    basalt = 'https://github.com/jesdga95/basalt'
    lmstudio = 'https://lmstudio.ai/download'
    strata = 'https://github.com/Niko1221/Strata/releases/latest'
}
if (-not $Install) {
    [pscustomobject]@{ engine=$Engine; source=$sources[$Engine]; mode='plan-only'; docker=$false; wsl=$false; requires='Official Windows installer, independently verified SHA256 and publisher' }
    return
}
if (-not $InstallerPath -or -not $ExpectedSha256 -or -not $ExpectedSigner) { throw 'Installer path, trusted SHA256 and expected publisher are required.' }
$file = Get-Item -LiteralPath $InstallerPath
if ($file.PSIsContainer -or $file.Extension -notin @('.exe','.msi')) { throw 'Only local EXE or MSI installers are supported.' }
if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne $ExpectedSha256) { throw 'SHA256 mismatch.' }
$sig = Get-AuthenticodeSignature -LiteralPath $file.FullName
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -ne $ExpectedSigner) { throw 'Installer signature or publisher mismatch.' }
if ($PSCmdlet.ShouldProcess($file.FullName, "Run verified $Engine installer")) {
    if ($file.Extension -eq '.msi') {
        $p = Start-Process msiexec.exe -ArgumentList ('/i "{0}"' -f $file.FullName) -Wait -PassThru
    } else {
        $p = Start-Process -FilePath $file.FullName -Wait -PassThru
    }
    if ($p.ExitCode -notin @(0,1641,3010)) { throw "Installer exit code: $($p.ExitCode)" }
    [pscustomobject]@{ engine=$Engine; exit_code=$p.ExitCode; mode='installer-exited'; reboot_required=($p.ExitCode -in @(1641,3010)) }
}
