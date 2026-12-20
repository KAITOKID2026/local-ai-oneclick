param([string]$Snapshot = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$script:Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:Chinese = $true

trap {
  $msg = [string]$_.Exception.Message
  try { [Windows.MessageBox]::Show(('启动失败: ' + $msg), '本地 AI 一键部署') | Out-Null } catch {}
  exit 1
}

function T([string]$English, [string]$Chinese) {
  if ($script:Chinese) { return $Chinese }
  return $English
}

# ---------- language picker ----------
$script:LangChoice = $null
if (-not $Snapshot) {
  $langXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Language / 语言" Height="170" Width="340" WindowStyle="ToolWindow"
        WindowStartupLocation="CenterScreen" ResizeMode="NoResize" ShowInTaskbar="False"
        Background="#0B0E13" FontFamily="Microsoft YaHei UI" TextOptions.TextFormattingMode="Display">
  <StackPanel Margin="24,20">
    <TextBlock Text="请选择语言 / Select language" Foreground="#C9D4E0" FontSize="13" HorizontalAlignment="Center" Margin="0,0,0,16"/>
    <UniformGrid Columns="2">
      <Button x:Name="btnZh" Content="简体中文" Margin="0,0,6,0" Padding="0,10" FontSize="13" Cursor="Hand"
              Background="#12B2E7" Foreground="#04121A" BorderThickness="0">
        <Button.Template>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Button.Template>
      </Button>
      <Button x:Name="btnEn" Content="English" Margin="6,0,0,0" Padding="0,10" FontSize="13" Cursor="Hand"
              Background="#1A222C" Foreground="#C9D4E0" BorderThickness="0">
        <Button.Template>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Button.Template>
      </Button>
    </UniformGrid>
  </StackPanel>
</Window>
'@
  $langWin = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$langXaml)))
  $langWin.FindName('btnZh').Add_Click({ $script:LangChoice = $true; $langWin.DialogResult = $true; $langWin.Close() })
  $langWin.FindName('btnEn').Add_Click({ $script:LangChoice = $false; $langWin.DialogResult = $true; $langWin.Close() })
  $null = $langWin.ShowDialog()
  if ($null -eq $script:LangChoice) { exit 0 }
  $script:Chinese = $script:LangChoice
}

# ---------- main window ----------
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="本地 AI 一键部署" Height="700" Width="960" MinHeight="580" MinWidth="840"
        WindowStartupLocation="CenterScreen" Background="#0B0E13" FontFamily="Microsoft YaHei UI"
        TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style x:Key="PrimaryBtn" TargetType="Button">
      <Setter Property="Background" Value="#12B2E7"/>
      <Setter Property="Foreground" Value="#04121A"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="20,10"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.35"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="GhostBtn" TargetType="Button">
      <Setter Property="Background" Value="#1A222C"/>
      <Setter Property="Foreground" Value="#C9D4E0"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="18,10"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#232D3A"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.35"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.Thumb>
                  <Thumb>
                    <Thumb.Template>
                      <ControlTemplate TargetType="Thumb">
                        <Border Background="#2E3A48" CornerRadius="4" Margin="1,0"/>
                      </ControlTemplate>
                    </Thumb.Template>
                  </Thumb>
                </Track.Thumb>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/>
                </Track.IncreaseRepeatButton>
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/>
                </Track.DecreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="EngineItem" TargetType="ListBoxItem">
      <Setter Property="Margin" Value="0,0,0,8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="card" Background="#161C25" CornerRadius="9" Padding="13,10"
                    BorderBrush="#1B2430" BorderThickness="1">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel>
                  <TextBlock Text="{Binding Name}" Foreground="#DDE5EE" FontSize="13" FontWeight="SemiBold"/>
                  <TextBlock Text="{Binding Sub}" Foreground="#7D8B9C" FontSize="11" Margin="0,3,0,0"/>
                </StackPanel>
                <Ellipse x:Name="selDot" Grid.Column="1" Width="8" Height="8" Fill="#12B2E7"
                         VerticalAlignment="Center" Visibility="Collapsed"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="card" Property="BorderBrush" Value="#2A3644"/>
              </Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="card" Property="Background" Value="#12222D"/>
                <Setter TargetName="card" Property="BorderBrush" Value="#12B2E7"/>
                <Setter TargetName="selDot" Property="Visibility" Value="Visible"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#C9D4E0"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="0,0,18,10"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="box" Width="16" Height="16" CornerRadius="4" Background="#0C1117"
                      BorderBrush="#33404F" BorderThickness="1" VerticalAlignment="Center">
                <Path x:Name="tick" Data="M 3,8 L 6.5,11.5 L 12,4.5" Stroke="#04121A" StrokeThickness="2"
                      Visibility="Collapsed" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
              </Border>
              <ContentPresenter Margin="7,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="box" Property="Background" Value="#12B2E7"/>
                <Setter TargetName="box" Property="BorderBrush" Value="#12B2E7"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="box" Property="BorderBrush" Value="#12B2E7"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Margin="26,22,26,18">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Grid Grid.Row="0" Margin="0,0,0,18">
      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
        <Border Width="42" Height="42" CornerRadius="11" Background="#12B2E7" VerticalAlignment="Center">
          <TextBlock Text="AI" Foreground="#04121A" FontSize="17" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <StackPanel Margin="13,0,0,0" VerticalAlignment="Center">
          <StackPanel Orientation="Horizontal">
            <TextBlock x:Name="txtTitle" Text="" Foreground="#F2F6FA" FontSize="20" FontWeight="SemiBold" VerticalAlignment="Center"/>
            <Border Background="#151B24" CornerRadius="10" Padding="10,4" Margin="10,0,0,0" VerticalAlignment="Center">
              <TextBlock Text="v2.0.1" Foreground="#7D8B9C" FontSize="11"/>
            </Border>
          </StackPanel>
          <TextBlock x:Name="txtSubtitle" Text="" Foreground="#7D8B9C" FontSize="12" Margin="0,3,0,0"/>
        </StackPanel>
      </StackPanel>
    </Grid>

    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="400"/>
        <ColumnDefinition Width="18"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <Border Grid.Column="0" Background="#10151D" CornerRadius="12" Padding="16,14" BorderBrush="#1B2430" BorderThickness="1">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <TextBlock x:Name="lblEngine" Text="" Foreground="#8B98A9" FontSize="12" FontWeight="SemiBold" Margin="2,0,2,10"/>
          <ListBox x:Name="lstEngine" Grid.Row="1" Background="Transparent" BorderThickness="0"
                   ItemContainerStyle="{StaticResource EngineItem}"
                   ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
          <TextBlock x:Name="lblComponents" Grid.Row="2" Text="" Foreground="#8B98A9" FontSize="12" FontWeight="SemiBold" Margin="2,10,2,8"/>
          <WrapPanel x:Name="cmpPanel" Grid.Row="3"/>
        </Grid>
      </Border>

      <Border Grid.Column="2" Background="#10151D" CornerRadius="12" Padding="16,14" BorderBrush="#1B2430" BorderThickness="1">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <TextBlock x:Name="lblOutput" Text="" Foreground="#8B98A9" FontSize="12" FontWeight="SemiBold" Margin="2,0,2,10"/>
          <RichTextBox x:Name="rtbOut" Grid.Row="1" Background="#0C1117" BorderThickness="0"
                       Foreground="#C9D4E0" FontFamily="Consolas" FontSize="12" IsReadOnly="True"
                       VerticalScrollBarVisibility="Auto" Padding="10"/>
        </Grid>
      </Border>
    </Grid>

    <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
      <Button x:Name="btnDeploy" Content="" Style="{StaticResource PrimaryBtn}" Margin="0,0,10,0"/>
      <Button x:Name="btnCheck" Content="" Style="{StaticResource GhostBtn}" Margin="0,0,10,0"/>
      <Button x:Name="btnInstall" Content="" Style="{StaticResource GhostBtn}" Margin="0,0,10,0"/>
      <Button x:Name="btnPlan" Content="" Style="{StaticResource GhostBtn}"/>
    </StackPanel>

    <TextBlock x:Name="txtFooter" Grid.Row="3" Text="" Foreground="#5E6C7C" FontSize="11" Margin="2,14,2,0"/>
  </Grid>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
$w = @{}
foreach ($n in @('txtTitle','txtSubtitle','lblEngine','lblComponents','lblOutput','txtFooter','lstEngine','cmpPanel','rtbOut','btnDeploy','btnCheck','btnInstall','btnPlan')) {
  $w[$n] = $win.FindName($n)
}

# ---------- bilingual labels ----------
$w.txtTitle.Text = (T 'Local AI Oneclick' '本地 AI 一键部署')
$w.txtSubtitle.Text = (T 'Choose an engine, check the environment, then deploy.' '选择方案 · 先检查环境 · 缺什么才问你要不要下载')
$w.lblEngine.Text = (T 'Deployment engine' '部署方案')
$w.lblComponents.Text = (T 'Optional components' '可选组件')
$w.lblOutput.Text = (T 'Output' '运行输出')
$w.txtFooter.Text = (T 'Scripts integrated from public upstream resources; component licenses belong to their respective owners; original scripts MIT.' '整合自公开上游资源 · 各组件许可归各自权利人 · 原创脚本以 MIT 提供')
$w.btnDeploy.Content = (T 'One-click deploy' '一键部署')
$w.btnCheck.Content = (T 'Check / Open Classic' '检测 / 打开经典版')
$w.btnInstall.Content = (T 'Install engine' '安装引擎')
$w.btnPlan.Content = (T 'Deployment plan' '部署计划')

# ---------- readable colored output (replaces raw JSON dumps) ----------
function Get-Brush([string]$Hex) { return (New-Object Windows.Media.BrushConverter).ConvertFromString($Hex) }
function Add-Log([string]$Text, [string]$Level) {
  if (-not $Level) { $Level = 'info' }
  $color = '#C9D4E0'
  if ($Level -eq 'ok') { $color = '#3FB950' }
  elseif ($Level -eq 'warn') { $color = '#D29922' }
  elseif ($Level -eq 'err') { $color = '#F85149' }
  elseif ($Level -eq 'head') { $color = '#4FC8F0' }
  elseif ($Level -eq 'muted') { $color = '#7D8B9C' }
  $p = New-Object Windows.Documents.Paragraph
  $p.Margin = New-Object Windows.Thickness(0, 0, 0, 4)
  $run = New-Object Windows.Documents.Run ([string]$Text)
  $run.Foreground = Get-Brush $color
  $p.Inlines.Add($run) | Out-Null
  $w.rtbOut.Document.Blocks.Add($p) | Out-Null
  $w.rtbOut.ScrollToEnd()
}
function Clear-Log { $w.rtbOut.Document.Blocks.Clear() }
function Set-ButtonsEnabled([bool]$Enabled) {
  $w.btnDeploy.IsEnabled = $Enabled
  $w.btnCheck.IsEnabled = $Enabled
  $w.btnInstall.IsEnabled = $Enabled
  $w.btnPlan.IsEnabled = $Enabled
}
function Translate-State([string]$State) {
  switch ($State) {
    'api-responsive'              { return (T 'running / API responding' '运行中 · API 响应') }
    'listener-present-unverified' { return (T 'port listening (identity unverified)' '端口在监听（未验证进程身份）') }
    'path-present-not-listening'  { return (T 'installed but not started' '已安装但未启动') }
    'configured-path-missing'     { return (T 'configured path missing' '配置路径不存在') }
    'unexpected-response'         { return (T 'responded but format unexpected' '有响应但格式不符') }
    'probe-failed'                { return (T 'probe failed (not running?)' '探测失败（可能未运行）') }
    'invalid-config'              { return (T 'invalid configuration' '配置无效') }
    'probe-not-configured'        { return (T 'no probe route configured' '未配置探测路由') }
    'unconfigured'                { return (T 'not configured' '未配置') }
    default                       { return $State }
  }
}
function Render-Diagnostics($diag) {
  Add-Log (T '=== System diagnostics (read-only) ===' '=== 系统诊断（只读） ===') 'head'
  Add-Log ((T 'OS' '操作系统') + ': ' + $diag.os) 'info'
  $cpu = @($diag.cpu | Where-Object { $_ })
  if ($cpu.Count) { Add-Log ((T 'CPU' '处理器') + ': ' + ($cpu -join ' / ')) 'info' }
  $ram = ((T 'Memory' '内存') + ': ' + $diag.total_ram_gib + ' GiB ' + (T 'total' '总计') + ' / ' + $diag.available_ram_gib + ' GiB ' + (T 'available' '可用'))
  Add-Log $ram ($(if ($diag.low_ram) { 'warn' } else { 'info' }))
  if ($diag.low_ram) { Add-Log (T 'Available memory is low; large models may fail to load.' '可用内存偏低，大模型可能无法加载。') 'warn' }
  $gpu = @($diag.nvidia_gpu_csv | Where-Object { $_ })
  if ($gpu.Count) { Add-Log ((T 'GPU' '显卡') + ': ' + ($gpu -join '; ')) 'ok' }
  else { Add-Log ((T 'GPU' '显卡') + ': ' + (T 'none detected' '未检测到')) 'muted' }
  $npu = @($diag.possible_npu_devices)
  if ($npu.Count) {
    $names = @($npu | ForEach-Object { if ($_ -is [string]) { $_ } else { [string]$_.FriendlyName } })
    Add-Log ((T 'NPU' 'NPU') + ': ' + ($names -join '; ')) 'ok'
  } else { Add-Log ((T 'NPU' 'NPU') + ': ' + (T 'none detected' '未检测到')) 'muted' }
  Add-Log (T 'Services:' '服务状态：') 'head'
  foreach ($s in (@($diag.services) | Where-Object { $null -ne $_ })) {
    $lvl = 'warn'
    if ($s.state -in @('api-responsive', 'listener-present-unverified')) { $lvl = 'ok' }
    $line = ('  ' + $s.name + ' — ' + (Translate-State $s.state))
    if ($s.port) { $line += (' (:' + $s.port + ')') }
    Add-Log $line $lvl
  }
}
function Render-Health($health) {
  Add-Log (T '=== Engine API health ===' '=== 引擎 API 健康 ===') 'head'
  $items = @($health | Where-Object { $null -ne $_ })
  if (-not $items.Count) { Add-Log (T 'No services configured.' '没有已配置的服务。') 'muted'; return }
  foreach ($h in $items) {
    $lvl = 'err'
    if ($h.state -eq 'api-responsive') { $lvl = 'ok' }
    elseif ($h.state -in @('unconfigured', 'probe-not-configured')) { $lvl = 'muted' }
    $line = ('  ' + $h.name + ' — ' + (Translate-State $h.state))
    if ($h.detail) { $line += (' (' + $h.detail + ')') }
    Add-Log $line $lvl
    if ($null -ne $h.configured_model_listed) {
      if ($h.configured_model_listed) { Add-Log ('    ' + (T 'Configured model is present in the engine.' '配置的模型已在引擎中。')) 'ok' }
      else { Add-Log ('    ' + (T 'Configured model not found in the engine (it will be downloaded on demand).' '引擎中未找到配置的模型（需要时会下载）。')) 'warn' }
    }
  }
}
function Translate-PlanAction([string]$Action) {
  switch ($Action) {
    'open-legacy-installer'   { return (T 'Open the classic deploy GUI' '打开经典版部署界面') }
    'install-verified-engine' { return (T 'Download and install the verified package' '下载并安装已验证安装包') }
    'open-upstream-source'    { return (T 'Open the upstream download page' '打开上游下载页') }
    'install-docker-desktop'  { return (T 'Install Docker Desktop (automatic during deploy)' '安装 Docker Desktop（部署时自动完成）') }
    'install-wsl'             { return (T 'Install WSL (automatic during deploy)' '安装 WSL（部署时自动完成）') }
    'configure'               { return (T 'Configure inside the engine' '在引擎内配置') }
    default                   { return $Action }
  }
}
function Translate-PlanStatus([string]$Status) {
  switch ($Status) {
    'available'               { return (T 'can be done automatically' '可自动完成') }
    'manual-install-required' { return (T 'manual install required' '需手动安装') }
    'manual-setup-required'   { return (T 'manual setup required' '需手动配置') }
    default                   { return $Status }
  }
}
function Render-Plan($plan) {
  Add-Log (T '=== Deployment plan ===' '=== 部署计划 ===') 'head'
  $engineLine = ((T 'Engine' '方案') + ': ' + $plan.engine)
  if ($plan.container_deployment) { $engineLine += (T ' (Docker containers)' '（Docker 容器）') }
  Add-Log $engineLine 'info'
  foreach ($st in @($plan.steps)) {
    $lvl = 'info'
    if ($st.status -eq 'available') { $lvl = 'ok' }
    elseif ($st.status -ne 'manual-setup-required') { $lvl = 'warn' }
    $line = ('  ' + $st.component + ' -> ' + (Translate-PlanAction $st.action) + ' [' + (Translate-PlanStatus $st.status) + ']')
    if ($st.source) { $line += ('  ' + $st.source) }
    Add-Log $line $lvl
  }
}
function Render-EnginePlan($plan) {
  $ver = (T 'unknown' '未知')
  if ($plan.version) { $ver = [string]$plan.version }
  Add-Log ((T 'Engine package' '引擎安装包') + ': ' + $plan.engine + '  v' + $ver) 'head'
  if ($plan.ready) {
    Add-Log (T 'A verified automatic installer is available.' '已有验证过的自动安装包，可直接安装。') 'ok'
  } else {
    Add-Log (T 'No verified automatic installer yet - manual install from upstream is required.' '暂无验证过的自动安装包——需要从上游手动安装。') 'warn'
  }
  if ($plan.source) { Add-Log ('  ' + $plan.source) 'muted' }
}
function Get-NativeChecks {
  $profiles = @('', 'services.json', 'services.lmstudio.json', 'services.strata.json')
  $config = Join-Path (Join-Path $script:Root 'config') $profiles[$script:EngineIndex]
  $diag = & (Join-Path $script:Root 'scripts\diagnose.ps1') -ConfigPath $config | ConvertFrom-Json
  $health = & (Join-Path $script:Root 'scripts\healthcheck.ps1') -ConfigPath $config | ConvertFrom-Json
  Render-Diagnostics $diag
  Render-Health $health
  return $health
}
function Get-SelectedAppComponents {
  $selected = @()
  for ($i = 2; $i -lt $script:ComponentBoxes.Count; $i++) {
    if ($script:ComponentBoxes[$i].IsChecked) { $selected += $script:ComponentIds[$i] }
  }
  return $selected
}

# ---------- engines ----------
$script:EngineIndex = 1
$engineDefs = @(
  @{ en = 'Classic - Docker + Ollama'; zh = '经典版 · Docker + Ollama'; sen = 'Existing one-click stack'; szh = '原有一键部署方案' },
  @{ en = 'Basalt - Windows Native';   zh = 'Basalt · Windows 原生';   sen = 'Native engine preview';      szh = '原生引擎预览' },
  @{ en = 'LM Studio - Windows Native';zh = 'LM Studio · Windows 原生';sen = 'Native engine preview';      szh = '原生引擎预览' },
  @{ en = 'Strata - Windows Native';   zh = 'Strata · Windows 原生';   sen = 'Native engine preview';      szh = '原生引擎预览' }
)
$engineItems = foreach ($e in $engineDefs) {
  [pscustomobject]@{ Name = (T $e.en $e.zh); Sub = (T $e.sen $e.szh) }
}
$w.lstEngine.ItemsSource = @($engineItems)
$w.lstEngine.SelectedIndex = $script:EngineIndex

# ---------- components ----------
$script:ComponentIds = @('docker','wsl','webui','search','langgraph','comfyui','embedding')
$componentDefs = @(
  @{ en = 'Docker Desktop (runtime)'; zh = 'Docker Desktop（运行环境）' },
  @{ en = 'WSL (Linux subsystem)'; zh = 'WSL（Linux 子系统）' },
  @{ en = 'Open WebUI'; zh = 'Open WebUI' },
  @{ en = 'Web search'; zh = '联网搜索' },
  @{ en = 'LangGraph'; zh = 'LangGraph' },
  @{ en = 'ComfyUI'; zh = 'ComfyUI' },
  @{ en = 'Knowledge base / embeddings'; zh = '知识库 / 向量嵌入' }
)
$script:ComponentBoxes = @()
foreach ($c in $componentDefs) {
  $cb = New-Object Windows.Controls.CheckBox
  $cb.Content = (T $c.en $c.zh)
  $script:ComponentBoxes += $cb
  $w.cmpPanel.Children.Add($cb) | Out-Null
}
$script:BoxDocker = $script:ComponentBoxes[0]
$script:BoxWsl = $script:ComponentBoxes[1]
$script:ComponentBoxes[2].IsChecked = $true

# 用户规则：选了 Docker 就必须把 WSL 一起装上，否则 Docker 没有意义。
$script:BoxDocker.Add_Click({
  if ($script:BoxDocker.IsChecked -and -not $script:BoxWsl.IsChecked) {
    $script:BoxWsl.IsChecked = $true
    Add-Log (T 'Docker depends on WSL - WSL was checked automatically.' 'Docker 依赖 WSL——已自动勾选 WSL。') 'muted'
  }
})
$script:BoxWsl.Add_Click({
  if (-not $script:BoxWsl.IsChecked -and $script:BoxDocker.IsChecked) {
    Add-Log (T 'Warning: Docker cannot run without WSL. WSL will be checked again automatically when deploying.' '注意：没有 WSL 时 Docker 无法运行。部署时会自动重新勾选 WSL。') 'warn'
  }
})

# 选中经典版卡片时自动勾选 Docker + WSL（仍可手动取消，部署时会按规则强制恢复）
$w.lstEngine.Add_SelectionChanged({
  $script:EngineIndex = $w.lstEngine.SelectedIndex
  if ($script:EngineIndex -eq 0) {
    $changed = $false
    if (-not $script:BoxDocker.IsChecked) { $script:BoxDocker.IsChecked = $true; $changed = $true }
    if (-not $script:BoxWsl.IsChecked) { $script:BoxWsl.IsChecked = $true; $changed = $true }
    if ($changed) { Add-Log (T 'Classic selected - Docker and WSL checked automatically (both are required).' '已选择经典版——自动勾选 Docker 和 WSL（两者都必装）。') 'muted' }
  }
})

Add-Log (T 'Welcome. Pick an engine and components on the left, then click "One-click deploy". Everything is checked first; already-installed parts are never reinstalled.' '欢迎使用。左侧选方案、勾组件，然后点「一键部署」。一切先检查，已装好的绝不重装。') 'muted'

# ---------- one-click deploy log tailing (reads the elevated child's log file) ----------
$script:DeployTimer = $null
$script:DeployLog = $null
$script:DeployProc = $null
$script:DeployPos = 0
$script:DeployBuf = ''
$script:DeployDone = $false

function Stop-DeployTail {
  if ($script:DeployTimer) { $script:DeployTimer.Stop(); $script:DeployTimer = $null }
}
function Finish-DeployTail([bool]$Ok, [string]$Extra) {
  Stop-DeployTail
  $script:DeployDone = $true
  Set-ButtonsEnabled $true
  if ($Ok) {
    Add-Log (T '=== Deployment finished ===' '=== 部署完成 ===') 'head'
    Add-Log ((T 'Open WebUI' 'Open WebUI') + ': http://localhost:3000') 'ok'
    Add-Log ((T 'SearXNG' 'SearXNG') + ': http://localhost:8080') 'ok'
    Add-Log ((T 'OpenTerminal' 'OpenTerminal') + ': http://localhost:8000/docs') 'ok'
    Add-Log (T 'You can close this window. Run "One-click deploy" again anytime to verify.' '可以关闭本窗口。随时再点「一键部署」复查。') 'muted'
  } else {
    Add-Log ((T '=== Deployment did not finish. See the red lines above. Log file: ' '=== 部署未完成，请查看上方红色日志。日志文件：') + $Extra) 'err'
    Add-Log ('  ' + $script:DeployLog) 'muted'
  }
}
function Start-DeployTail([string]$LogFile, $Proc) {
  Stop-DeployTail
  $script:DeployLog = $LogFile
  $script:DeployProc = $Proc
  $script:DeployPos = 0
  $script:DeployBuf = ''
  $script:DeployDone = $false
  $timer = New-Object Windows.Threading.DispatcherTimer
  $timer.Interval = [TimeSpan]::FromMilliseconds(600)
  $timer.Add_Tick({
    try {
      if ($script:DeployLog -and (Test-Path -LiteralPath $script:DeployLog)) {
        $bytes = [IO.File]::ReadAllBytes($script:DeployLog)
        if ($bytes.Length -lt $script:DeployPos) { $script:DeployPos = 0; $script:DeployBuf = '' }
        if ($bytes.Length -gt $script:DeployPos) {
          $text = [Text.Encoding]::UTF8.GetString($bytes, [int]$script:DeployPos, [int]($bytes.Length - $script:DeployPos))
          $script:DeployPos = $bytes.Length
          $chunk = $script:DeployBuf + $text
          $script:DeployBuf = ''
          $lines = @($chunk -split "`r?`n")
          if (-not $chunk.EndsWith("`n")) {
            $script:DeployBuf = $lines[$lines.Count - 1]
            if ($lines.Count -gt 1) { $lines = @($lines[0..($lines.Count - 2)]) } else { $lines = @() }
          }
          foreach ($line in $lines) {
            $line = $line.TrimEnd("`r").TrimEnd()
            if (-not $line) { continue }
            if ($line -match '__DEPLOY_DONE__\s+(ok|fail)') {
              Finish-DeployTail ($matches[1] -eq 'ok') ''
              return
            }
            if ($line -match '^\[(\d{2}:\d{2}:\d{2})\]\[(\w+)\]\s*(.*)$') { Add-Log $matches[3] $matches[2] }
            else { Add-Log $line 'info' }
          }
        }
      }
      if ($script:DeployProc -and $script:DeployProc.HasExited -and -not $script:DeployDone) {
        Finish-DeployTail $false (T 'The deploy process exited without a completion marker.' '部署进程已退出但没有完成标记。')
      }
    } catch {
      Add-Log ((T 'Log watcher error: ' '日志监视出错：') + $_.Exception.Message) 'err'
      Stop-DeployTail
      $script:DeployDone = $true
      Set-ButtonsEnabled $true
    }
  })
  $script:DeployTimer = $timer
  $timer.Start()
}

# ---------- handlers ----------
$w.btnDeploy.Add_Click({
  try {
    if ($script:EngineIndex -eq 0) {
      # 经典版：真正开始部署（提权子进程跑 Invoke-Deploy，日志实时回显到本窗口）
      if (-not $script:BoxDocker.IsChecked) {
        $script:BoxDocker.IsChecked = $true
        Add-Log (T 'Classic requires Docker - it was checked again automatically.' '经典版必须使用 Docker——已自动重新勾选。') 'warn'
      }
      if (-not $script:BoxWsl.IsChecked) {
        $script:BoxWsl.IsChecked = $true
        Add-Log (T 'Docker depends on WSL - WSL was checked again automatically (Docker cannot run without it).' 'Docker 依赖 WSL——已自动重新勾选 WSL（没有它 Docker 无法运行）。') 'warn'
      }
      $q = [Windows.MessageBox]::Show((T 'Deploy the classic stack now? Administrator permission is required. Missing Docker/WSL will be installed and missing images/models will be downloaded (several GB). Already-installed parts are never reinstalled.' '现在部署经典版？需要管理员权限。缺少 Docker/WSL 会自动安装，缺失镜像和模型会下载（数 GB）。已装好的不会重装。'), (T 'One-click deploy' '一键部署'), [Windows.MessageBoxButton]::YesNo, [Windows.MessageBoxImage]::Information)
      if ($q -ne [Windows.MessageBoxResult]::Yes) { return }
      Clear-Log
      Add-Log (T 'Starting deployment with administrator permission. Progress will stream here...' '正在以管理员权限启动部署，进度会实时显示在这里……') 'head'
      $child = Join-Path $script:Root 'scripts\run-deploy.ps1'
      $logFile = Join-Path $env:TEMP ('ai-oneclick-deploy-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
      $argList = ('-NoProfile -ExecutionPolicy Bypass -File "{0}" -LogFile "{1}" -AllowModelPull -AllowImagePull' -f $child, $logFile)
      Set-ButtonsEnabled $false
      try {
        $proc = Start-Process powershell.exe -Verb RunAs -PassThru -ArgumentList $argList
      } catch {
        Add-Log ((T 'Administrator permission was not granted: ' '未能获得管理员授权：') + $_.Exception.Message) 'err'
        Set-ButtonsEnabled $true
        return
      }
      Start-DeployTail $logFile $proc
      return
    }
    # 原生引擎：真实检测 + 部署计划 + 可执行的引导（原生方案不装 Docker/WSL）
    Clear-Log
    Add-Log (T 'Running environment checks...' '正在执行环境检测……') 'head'
    $health = Get-NativeChecks
    $engine = @('', 'basalt', 'lmstudio', 'strata')[$script:EngineIndex]
    if ($script:BoxDocker.IsChecked -or $script:BoxWsl.IsChecked) {
      Add-Log (T 'Note: Docker/WSL are only used by the classic edition; native engines do not install them.' '提示：Docker/WSL 仅经典版使用，原生引擎不会安装它们。') 'muted'
    }
    try {
      $ep = & (Join-Path $script:Root 'scripts\install-engine.ps1') -Engine $engine
      Render-EnginePlan $ep
      if (-not $ep.ready) {
        $anyUp = @($health | Where-Object { $_.state -eq 'api-responsive' }).Count -gt 0
        if ($anyUp) {
          Add-Log (T 'The engine API is already responding. Configure components marked "manual setup" inside the engine.' '引擎 API 已在响应。标记「需手动配置」的组件请在引擎内完成设置。') 'ok'
        } else {
          Add-Log (T 'The engine is not running yet.' '引擎尚未运行。') 'warn'
          $q = [Windows.MessageBox]::Show((T 'There is no verified automatic installer for this engine yet. Open the upstream download page? After installing and starting it, click "One-click deploy" again to re-check automatically.' '该引擎暂无验证过的自动安装包。是否打开上游下载页？安装并启动后再点「一键部署」，会自动复查。'), (T 'Download' '下载'), [Windows.MessageBoxButton]::YesNo, [Windows.MessageBoxImage]::Question)
          if ($q -eq [Windows.MessageBoxResult]::Yes) { Start-Process $ep.source }
        }
      }
    } catch {
      Add-Log ((T 'Could not read engine package info: ' '引擎安装包信息读取失败：') + $_.Exception.Message) 'warn'
    }
    try {
      $plan = & (Join-Path $script:Root 'scripts\deploy-plan.ps1') -Engine $engine -Components (Get-SelectedAppComponents)
      Render-Plan $plan
    } catch {
      Add-Log ((T 'Could not generate the plan: ' '生成部署计划失败：') + $_.Exception.Message) 'err'
    }
  } catch {
    Add-Log $_.Exception.Message 'err'
    Set-ButtonsEnabled $true
  }
})

$w.btnCheck.Add_Click({
  $w.btnCheck.IsEnabled = $false
  try {
    if ($script:EngineIndex -eq 0) {
      $q = [Windows.MessageBox]::Show((T 'Classic uses Docker and Ollama and requires administrator access. Continue?' '经典版使用 Docker 和 Ollama，需要管理员权限。是否继续？'), (T 'Classic' '经典版'), [Windows.MessageBoxButton]::YesNo, [Windows.MessageBoxImage]::Warning)
      if ($q -eq [Windows.MessageBoxResult]::Yes) {
        $legacy = Join-Path $script:Root 'gui.ps1'
        Start-Process powershell.exe -Verb RunAs -ArgumentList ('-STA -NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $legacy)
      }
      return
    }
    Clear-Log
    Add-Log (T 'Running read-only checks...' '正在执行只读检测……') 'head'
    $null = Get-NativeChecks
  } catch { Add-Log $_.Exception.Message 'err' }
  finally { $w.btnCheck.IsEnabled = $true }
})

$w.btnInstall.Add_Click({
  if ($script:EngineIndex -eq 0) {
    Clear-Log
    Add-Log (T 'Classic edition: use "One-click deploy" here, or open the classic GUI via "Check".' '经典版：请直接点「一键部署」，或用「检测」打开经典版界面。') 'muted'
    return
  }
  try {
    $engine = @('', 'basalt', 'lmstudio', 'strata')[$script:EngineIndex]
    $installer = Join-Path $script:Root 'scripts\install-engine.ps1'
    $plan = & $installer -Engine $engine
    Render-EnginePlan $plan
    if (-not $plan.ready) {
      $q = [Windows.MessageBox]::Show((T 'Verified automatic installer is unavailable. Open the upstream page?' '暂无已验证的自动安装包。是否打开上游下载页面？'), (T 'Download' '下载'), [Windows.MessageBoxButton]::YesNo)
      if ($q -eq [Windows.MessageBoxResult]::Yes) { Start-Process $plan.source }
      return
    }
    $folder = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
      $folder.Description = (T 'Choose an existing installer download directory' '选择已有的安装包下载目录')
      if ($folder.ShowDialog() -ne 'OK') { return }
      $q = [Windows.MessageBox]::Show((T "Download and run verified $engine installer?" "是否下载并运行已验证的 $engine 安装包？"), (T 'Install' '安装'), [Windows.MessageBoxButton]::YesNo)
      if ($q -ne [Windows.MessageBoxResult]::Yes) { return }
      $w.btnInstall.IsEnabled = $false
      Add-Log (T 'Downloading and installing. Please wait...' '正在下载并安装，请稍候……') 'head'
      $out = & $installer -Engine $engine -DownloadDirectory $folder.SelectedPath -Install | Out-String
      foreach ($line in ($out -split "`r?`n")) { if ($line.Trim()) { Add-Log $line.Trim() 'muted' } }
      Add-Log (T 'The install command finished. See the output above for results.' '安装命令已结束，结果见上方输出。') 'ok'
    } finally { $folder.Dispose(); $w.btnInstall.IsEnabled = $true }
  } catch { Add-Log $_.Exception.Message 'err' }
})

$w.btnPlan.Add_Click({
  try {
    $engine = @('classic', 'basalt', 'lmstudio', 'strata')[$script:EngineIndex]
    if ($engine -eq 'classic') {
      $selected = @()
      for ($i = 0; $i -lt $script:ComponentBoxes.Count; $i++) {
        if ($script:ComponentBoxes[$i].IsChecked) { $selected += $script:ComponentIds[$i] }
      }
    } else {
      $selected = @(Get-SelectedAppComponents)
    }
    $plan = & (Join-Path $script:Root 'scripts\deploy-plan.ps1') -Engine $engine -Components $selected
    Clear-Log
    Render-Plan $plan
    if ($engine -ne 'classic' -and ($script:BoxDocker.IsChecked -or $script:BoxWsl.IsChecked)) {
      Add-Log (T 'Note: Docker/WSL are only used by the classic edition and are not part of this plan.' '提示：Docker/WSL 仅经典版使用，此方案不包含它们。') 'muted'
    }
  } catch { Add-Log $_.Exception.Message 'err' }
})

# ---------- snapshot / run ----------
if ($Snapshot) {
  $w.lstEngine.SelectedIndex = 1
  $script:EngineIndex = 1
  Clear-Log
  Add-Log '=== 系统诊断（只读） ===' 'head'
  Add-Log '操作系统: Microsoft Windows 11 Home China' 'info'
  Add-Log '内存: 31.2 GiB 总计 / 18.4 GiB 可用' 'info'
  Add-Log '显卡: NVIDIA GeForce RTX 4060 Laptop GPU, 8188 MiB' 'ok'
  Add-Log '服务状态：' 'head'
  Add-Log '  basalt — 运行中 · API 响应 (:8090)' 'ok'
  Add-Log '  mineru — 已安装但未启动 (:8000)' 'warn'
  Add-Log '=== 引擎 API 健康 ===' 'head'
  Add-Log '  basalt — 运行中 · API 响应 (HTTP 200)' 'ok'
  Add-Log '    配置的模型已在引擎中。' 'ok'
  Add-Log '提示：Docker/WSL 仅经典版使用，原生引擎不会安装它们。' 'muted'
  $win.Left = -4000
  $win.Top = -4000
  $win.ShowInTaskbar = $false
  $win.Show()
  $win.UpdateLayout()
  Start-Sleep -Milliseconds 700
  $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$win.ActualWidth), ([int]$win.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
  $bmp.Render($win)
  $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
  $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp)) | Out-Null
  $fs = [IO.File]::Create($Snapshot)
  try { $enc.Save($fs) } finally { $fs.Close() }
  $win.Close()
  Write-Output ('snapshot=' + $Snapshot)
  exit 0
}

$null = $win.ShowDialog()