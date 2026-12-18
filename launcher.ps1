[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$root = $PSScriptRoot
$form = New-Object Windows.Forms.Form
$form.Text = 'Local AI Oneclick - V2 Preview'
$form.Size = New-Object Drawing.Size(850,650)
$form.StartPosition = 'CenterScreen'
$pick = New-Object Windows.Forms.ComboBox
$pick.DropDownStyle = 'DropDownList'
$pick.SetBounds(15,15,400,30)
[void]$pick.Items.AddRange([object[]]@('Classic - Docker + Ollama','Basalt - Windows Native','LM Studio - Windows Native','Strata - Windows Native'))
$pick.SelectedIndex = 1
$button = New-Object Windows.Forms.Button
$button.Text = 'Check / Open Classic'
$button.SetBounds(430,15,200,30)
$install = New-Object Windows.Forms.Button
$install.Text = 'Install engine'
$install.SetBounds(640,15,175,30)
$install.Add_Click({
    if ($pick.SelectedIndex -eq 0) {
        $out.Text = 'Use the Classic deployment interface.'
        return
    }
    try {
        $engine = @('', 'basalt','lmstudio','strata')[$pick.SelectedIndex]
        $script = Join-Path $root 'scripts\install-engine.ps1'
        $plan = & $script -Engine $engine
        $out.Text = ($plan | Format-List | Out-String)
        if (-not $plan.ready) {
            if ([Windows.Forms.MessageBox]::Show('Verified automatic installer is unavailable. Open the upstream page?', 'Download', 'YesNo') -eq 'Yes') {
                Start-Process $plan.source
            }
            return
        }
        $folder = New-Object Windows.Forms.FolderBrowserDialog
        try {
            $folder.Description = 'Choose an existing installer download directory'
            if ($folder.ShowDialog() -ne 'OK') { return }
            if ([Windows.Forms.MessageBox]::Show("Download and run verified $engine installer?", 'Install', 'YesNo') -ne 'Yes') { return }
            $install.Enabled = $false
            $out.Text = 'Downloading and installing. Please wait...'
            $form.Refresh()
            $out.Text = (& $script -Engine $engine -DownloadDirectory $folder.SelectedPath -Install | Out-String)
        } finally { $folder.Dispose(); $install.Enabled = $true }
    } catch { $out.Text = $_.Exception.Message }
})
$out = New-Object Windows.Forms.TextBox
$out.Multiline = $true
$out.ReadOnly = $true
$out.ScrollBars = 'Both'
$out.WordWrap = $false
$out.SetBounds(15,155,800,435)
$out.Anchor = 'Top, Bottom, Left, Right'
$out.Text = 'Native preview: read-only diagnostics. Install and start your engine separately. No Docker or WSL is installed by native checks.'
$profiles = @('', 'services.json','services.lmstudio.json','services.strata.json')
$button.Add_Click({
    $button.Enabled = $false
    try {
        if ($pick.SelectedIndex -eq 0) {
            if ([Windows.Forms.MessageBox]::Show('Classic uses Docker and Ollama and requires administrator access. Continue?', 'Classic', 'YesNo', 'Warning') -eq 'Yes') {
                $legacy = Join-Path $root 'gui.ps1'
                Start-Process powershell.exe -Verb RunAs -ArgumentList ('-STA -NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $legacy)
            }
        } else {
            $config = Join-Path (Join-Path $root 'config') $profiles[$pick.SelectedIndex]
            $out.Text = 'Running read-only checks...'
            $form.Refresh()
            $diag = & (Join-Path $root 'scripts\diagnose.ps1') -ConfigPath $config
            $health = & (Join-Path $root 'scripts\healthcheck.ps1') -ConfigPath $config
            $out.Text = "Diagnostics:`r`n$diag`r`n`r`nAPI health:`r`n$health"
        }
    } catch { $out.Text = $_.Exception.Message }
    finally { $button.Enabled = $true }
})
$components = New-Object Windows.Forms.CheckedListBox
$components.SetBounds(15,55,400,90)
$components.CheckOnClick = $true
[void]$components.Items.AddRange([object[]]@('webui','search','langgraph','comfyui','embedding'))
$components.SetItemChecked(0,$true)
$planButton = New-Object Windows.Forms.Button
$planButton.Text = 'Deployment plan'
$planButton.SetBounds(430,55,200,30)
$planButton.Add_Click({
    try {
        $engine = @('classic','basalt','lmstudio','strata')[$pick.SelectedIndex]
        $selected = @($components.CheckedItems | ForEach-Object { [string]$_ })
        $plan = & (Join-Path $root 'scripts\deploy-plan.ps1') -Engine $engine -Components $selected
        $out.Text = ($plan | ConvertTo-Json -Depth 6)
    } catch { $out.Text = $_.Exception.Message }
})
$form.Controls.AddRange([Windows.Forms.Control[]]@($pick,$button,$install,$out,$components,$planButton))
[void]$form.ShowDialog()
