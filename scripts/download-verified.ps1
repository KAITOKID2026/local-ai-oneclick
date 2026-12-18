[CmdletBinding(SupportsShouldProcess)]
param(
 [Parameter(Mandatory)][uri]$Uri,
 [Parameter(Mandatory)][string]$Destination,
 [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSha256
)
$ErrorActionPreference = 'Stop'
if (-not $Uri.IsAbsoluteUri -or $Uri.Scheme -ne 'https' -or $Uri.UserInfo) { throw 'An HTTPS URL without credentials is required.' }
$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if (Test-Path -LiteralPath $target) {
 if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -eq $ExpectedSha256) {
  [pscustomobject]@{path=$target;status='already-verified'}
  return
 }
 throw 'Destination exists with a different checksum; refusing to overwrite.'
}
$parent = Split-Path -Parent $target
if (-not (Test-Path -LiteralPath $parent -PathType Container)) { throw 'Destination directory must already exist.' }
if (-not $PSCmdlet.ShouldProcess($target,'Download and verify SHA256')) { return }
$temp = Join-Path $parent ('.download-' + [guid]::NewGuid().ToString() + '.partial')
try {
 $request = [System.Net.HttpWebRequest]::Create($Uri)
 $request.AllowAutoRedirect = $false
 $request.Timeout = 30000
 $request.ReadWriteTimeout = 30000
 $response = $request.GetResponse()
 try {
  if ([int]$response.StatusCode -ne 200) { throw 'Expected HTTP 200; redirects require a separately verified URL.' }
  $inputStream = $response.GetResponseStream()
  try {
   $outputStream = [System.IO.File]::Open($temp,[System.IO.FileMode]::CreateNew)
   try { $inputStream.CopyTo($outputStream) } finally { $outputStream.Dispose() }
  } finally { $inputStream.Dispose() }
 } finally { $response.Dispose() }
 if ((Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $ExpectedSha256) { throw 'Downloaded file checksum mismatch.' }
 [System.IO.File]::Move($temp,$target)
 [pscustomobject]@{path=$target;status='downloaded-verified'}
} finally {
 if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
}
