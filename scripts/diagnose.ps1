[CmdletBinding()]
param([string]$ConfigPath = (Join-Path $PSScriptRoot '..\config\services.json'))
$ErrorActionPreference = 'Stop'
$config = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($config.schema_version -ne 1) { throw 'Unsupported configuration schema.' }
$os = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor
$gpu = @()
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    $gpu = @( & nvidia-smi --query-gpu=name,memory.total,memory.used --format=csv,noheader,nounits )
}
$npu = @()
if (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue) {
    $npu = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -match '\bNPU\b|Neural Processing|\bAI Boost\b' } | Select-Object FriendlyName,Status)
}
$services = foreach ($entry in $config.services.PSObject.Properties) {
    $s = $entry.Value
    $pathExists = if ($s.root) { Test-Path -LiteralPath $s.root -PathType Container } else { $null }
    $exeExists = if ($s.root -and $s.executable) { Test-Path -LiteralPath (Join-Path $s.root $s.executable) -PathType Leaf } else { $null }
    $listeners = @()
    if ($s.port) {
        $listeners = @(Get-NetTCPConnection -State Listen -LocalPort $s.port -ErrorAction SilentlyContinue | Select-Object LocalAddress,OwningProcess,@{Name='process_name';Expression={ (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName }})
    }
    $state = if ($listeners.Count) { 'listener-present-unverified' } elseif ($exeExists -eq $true -or $pathExists -eq $true) { 'path-present-not-listening' } elseif ($s.root) { 'configured-path-missing' } else { 'unconfigured' }
    [pscustomobject]@{ state=$state; name=$entry.Name; root=$s.root; path_exists=$pathExists; executable_exists=$exeExists; port=$s.port; listeners=$listeners }
}
$free = [math]::Round($os.FreePhysicalMemory / 1MB,2)
[pscustomobject]@{
    mode='read-only'
    os=$os.Caption
    cpu=@($cpu | Select-Object -ExpandProperty Name)
    total_ram_gib=[math]::Round($os.TotalVisibleMemorySize / 1MB,2)
    available_ram_gib=$free
    low_ram=($free -lt $config.resources.min_available_ram_gb)
    nvidia_gpu_csv=$gpu
    possible_npu_devices=$npu
    services=@($services)
} | ConvertTo-Json -Depth 8
