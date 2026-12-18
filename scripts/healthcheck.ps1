[CmdletBinding()]
param([string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\services.json'))
$ErrorActionPreference = 'Stop'
$config = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($config.schema_version -ne 1) { throw 'Unsupported configuration schema.' }
$routes = @{ basalt='/models'; lmstudio='/v1/models'; comfyui='/system_stats'; webui='/health' }
$results = foreach ($entry in $config.services.PSObject.Properties) {
    $s = $entry.Value
    $name = $entry.Name
    $state = 'unconfigured'
    $detail = $null
    $modelPresent = $null
    if ($s.port) {
        if ($s.host -ne '127.0.0.1' -or [int]$s.port -lt 1 -or [int]$s.port -gt 65535) {
            $state = 'invalid-config'
        } elseif (-not $routes.ContainsKey($name)) {
            $state = 'probe-not-configured'
        } else {
            $uri = 'http://127.0.0.1:{0}{1}' -f [int]$s.port,$routes[$name]
            try {
                $request = [System.Net.HttpWebRequest]::Create($uri)
                $request.Method = 'GET'
                $request.Proxy = $null
                $request.AllowAutoRedirect = $false
                $request.Timeout = 3000
                $request.ReadWriteTimeout = 3000
                $response = $request.GetResponse()
                try {
                    $status = [int]$response.StatusCode
                    $state = 'unexpected-response'
                    if ($status -ge 200 -and $status -lt 300) {
                        $reader = New-Object System.IO.StreamReader($response.GetResponseStream())
                        try {
                            $buffer = New-Object char[] 65537
                            $count = $reader.ReadBlock($buffer,0,$buffer.Length)
                            if ($count -gt 65536) { throw 'Response exceeds diagnostic limit.' }
                            $body = [string]::new($buffer,0,$count) | ConvertFrom-Json
                        } finally { $reader.Dispose() }
                        if ($name -in @('basalt','lmstudio') -and $null -ne $body.data) {
                            $state = 'api-responsive'
                            if ($s.model) { $modelPresent = @($body.data | Where-Object { $_.id -eq $s.model }).Count -gt 0 }
                        } elseif ($name -eq 'comfyui' -and $null -ne $body.system) {
                            $state = 'api-responsive'
                        } elseif ($name -eq 'webui' -and $body.status -eq $true) {
                            $state = 'api-responsive'
                        }
                    }
                    $detail = "HTTP $status"
                } finally { $response.Dispose() }
            } catch {
                $state = 'probe-failed'
                $detail = $_.Exception.Message
            }
        }
    }
    [pscustomobject]@{ name=$name; state=$state; detail=$detail; configured_model_listed=$modelPresent }
}
@($results) | ConvertTo-Json -Depth 5
