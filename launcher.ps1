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
$out = New-Object Windows.Forms.TextBox
$out.Multiline = $true
$out.ReadOnly = $true
$out.ScrollBars = 'Both'
$out.WordWrap = $false
$out.SetBounds(15,60,800,530)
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
$form.Controls.AddRange([Windows.Forms.Control[]]@($pick,$button,$out))
[void]$form.ShowDialog()
