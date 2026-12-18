[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$root = $PSScriptRoot
$language = New-Object Windows.Forms.Form
$language.Text = 'Language / 语言'
$language.ClientSize = New-Object Drawing.Size(320,120)
$language.StartPosition = 'CenterScreen'
$language.FormBorderStyle = 'FixedDialog'
$language.MaximizeBox = $false
$language.MinimizeBox = $false
$zhButton = New-Object Windows.Forms.Button
$zhButton.Text = '简体中文'
$zhButton.SetBounds(15,35,140,45)
$zhButton.DialogResult = 'Yes'
$enButton = New-Object Windows.Forms.Button
$enButton.Text = 'English'
$enButton.SetBounds(165,35,140,45)
$enButton.DialogResult = 'No'
$language.Controls.AddRange([Windows.Forms.Control[]]@($zhButton,$enButton))
$choice = $language.ShowDialog()
$language.Dispose()
if ($choice -notin @('Yes','No')) { return }
$script:Chinese = ($choice -eq 'Yes')
function T([string]$English,[string]$Chinese) {
    if ($script:Chinese) { return $Chinese }
    return $English
}
$form = New-Object Windows.Forms.Form
$form.Text = (T 'Local AI Oneclick - V2 Preview' '本地 AI 一键部署 - V2 预览版')
$form.Size = New-Object Drawing.Size(850,650)
$form.StartPosition = 'CenterScreen'
$pick = New-Object Windows.Forms.ComboBox
$pick.DropDownStyle = 'DropDownList'
$pick.SetBounds(15,15,400,30)
[void]$pick.Items.AddRange([object[]]@((T 'Classic - Docker + Ollama' '经典版 - Docker + Ollama'),(T 'Basalt - Windows Native' 'Basalt - Windows 原生'),(T 'LM Studio - Windows Native' 'LM Studio - Windows 原生'),(T 'Strata - Windows Native' 'Strata - Windows 原生')))
$pick.SelectedIndex = 1
$button = New-Object Windows.Forms.Button
$button.Text = (T 'Check / Open Classic' '检测 / 打开经典版')
$button.SetBounds(430,15,200,30)
$install = New-Object Windows.Forms.Button
$install.Text = (T 'Install engine' '安装引擎')
$install.SetBounds(640,15,175,30)
$install.Add_Click({
    if ($pick.SelectedIndex -eq 0) {
        $out.Text = (T 'Use the Classic deployment interface.' '请使用经典版部署界面。')
        return
    }
    try {
        $engine = @('', 'basalt','lmstudio','strata')[$pick.SelectedIndex]
        $script = Join-Path $root 'scripts\install-engine.ps1'
        $plan = & $script -Engine $engine
        $out.Text = ($plan | Format-List | Out-String)
        if (-not $plan.ready) {
            if ([Windows.Forms.MessageBox]::Show((T 'Verified automatic installer is unavailable. Open the upstream page?' '暂无已验证的自动安装包。是否打开上游下载页面？'), (T 'Download' '下载'), 'YesNo') -eq 'Yes') {
                Start-Process $plan.source
            }
            return
        }
        $folder = New-Object Windows.Forms.FolderBrowserDialog
        try {
            $folder.Description = (T 'Choose an existing installer download directory' '选择已有的安装包下载目录')
            if ($folder.ShowDialog() -ne 'OK') { return }
            if ([Windows.Forms.MessageBox]::Show((T "Download and run verified $engine installer?" "是否下载并运行已验证的 $engine 安装包？"), (T 'Install' '安装'), 'YesNo') -ne 'Yes') { return }
            $install.Enabled = $false
            $out.Text = (T 'Downloading and installing. Please wait...' '正在下载并安装，请稍候……')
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
$out.Text = (T 'Native preview: read-only diagnostics. Install and start your engine separately. No Docker or WSL is installed by native checks.' '原生预览版：支持只读检测。部分引擎仍需手动安装和启动。原生检测不会安装 Docker 或 WSL。')
$profiles = @('', 'services.json','services.lmstudio.json','services.strata.json')
$button.Add_Click({
    $button.Enabled = $false
    try {
        if ($pick.SelectedIndex -eq 0) {
            if ([Windows.Forms.MessageBox]::Show((T 'Classic uses Docker and Ollama and requires administrator access. Continue?' '经典版使用 Docker 和 Ollama，需要管理员权限。是否继续？'), (T 'Classic' '经典版'), 'YesNo', 'Warning') -eq 'Yes') {
                $legacy = Join-Path $root 'gui.ps1'
                Start-Process powershell.exe -Verb RunAs -ArgumentList ('-STA -NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $legacy)
            }
        } else {
            $config = Join-Path (Join-Path $root 'config') $profiles[$pick.SelectedIndex]
            $out.Text = (T 'Running read-only checks...' '正在执行只读检测……')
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
$componentIds = @('webui','search','langgraph','comfyui','embedding')
[void]$components.Items.AddRange([object[]]@('Open WebUI',(T 'Web search' '联网搜索'),'LangGraph','ComfyUI',(T 'Knowledge base / embeddings' '知识库 / 向量嵌入')))
$components.SetItemChecked(0,$true)
$planButton = New-Object Windows.Forms.Button
$planButton.Text = (T 'Deployment plan' '部署计划')
$planButton.SetBounds(430,55,200,30)
$planButton.Add_Click({
    try {
        $engine = @('classic','basalt','lmstudio','strata')[$pick.SelectedIndex]
        $selected = @($components.CheckedIndices | ForEach-Object { $componentIds[[int]$_] })
        $plan = & (Join-Path $root 'scripts\deploy-plan.ps1') -Engine $engine -Components $selected
        $out.Text = ($plan | ConvertTo-Json -Depth 6)
    } catch { $out.Text = $_.Exception.Message }
})
$form.Controls.AddRange([Windows.Forms.Control[]]@($pick,$button,$install,$out,$components,$planButton))
[void]$form.ShowDialog()
