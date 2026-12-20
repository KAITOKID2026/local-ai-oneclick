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
      <Setter Property="Focusable" Value="False"/>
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
              <TextBlock Text="v2.0.0" Foreground="#7D8B9C" FontSize="11"/>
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
          <TextBox x:Name="txtOut" Grid.Row="1" Background="#0C1117" BorderThickness="0" Foreground="#C9D4E0"
                   FontFamily="Consolas" FontSize="12" IsReadOnly="True" TextWrapping="Wrap"
                   VerticalScrollBarVisibility="Auto" Padding="10"/>
        </Grid>
      </Border>
    </Grid>

    <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
      <Button x:Name="btnCheck" Content="" Style="{StaticResource PrimaryBtn}" Margin="0,0,10,0"/>
      <Button x:Name="btnInstall" Content="" Style="{StaticResource GhostBtn}" Margin="0,0,10,0"/>
      <Button x:Name="btnPlan" Content="" Style="{StaticResource GhostBtn}"/>
    </StackPanel>

    <TextBlock x:Name="txtFooter" Grid.Row="3" Text="" Foreground="#5E6C7C" FontSize="11" Margin="2,14,2,0"/>
  </Grid>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
$w = @{}
foreach ($n in @('txtTitle','txtSubtitle','lblEngine','lblComponents','lblOutput','txtFooter','lstEngine','cmpPanel','txtOut','btnCheck','btnInstall','btnPlan')) {
  $w[$n] = $win.FindName($n)
}

# ---------- bilingual labels ----------
$w.txtTitle.Text = (T 'Local AI Oneclick' '本地 AI 一键部署')
$w.txtSubtitle.Text = (T 'Choose an engine, check the environment, then deploy.' '选择方案 · 先检查环境 · 缺什么才问你要不要下载')
$w.lblEngine.Text = (T 'Deployment engine' '部署方案')
$w.lblComponents.Text = (T 'Optional components' '可选组件')
$w.lblOutput.Text = (T 'Output' '运行输出')
$w.txtFooter.Text = (T 'Scripts integrated from public upstream resources; component licenses belong to their respective owners; original scripts MIT.' '整合自公开上游资源 · 各组件许可归各自权利人 · 原创脚本以 MIT 提供')
$w.btnCheck.Content = (T 'Check / Open Classic' '检测 / 打开经典版')
$w.btnInstall.Content = (T 'Install engine' '安装引擎')
$w.btnPlan.Content = (T 'Deployment plan' '部署计划')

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
$w.lstEngine.Add_SelectionChanged({ $script:EngineIndex = $w.lstEngine.SelectedIndex })

# ---------- components ----------
$script:ComponentIds = @('webui','search','langgraph','comfyui','embedding')
$componentDefs = @(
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
$script:ComponentBoxes[0].IsChecked = $true

$w.txtOut.Text = (T 'Native preview: read-only diagnostics. Install and start your engine separately. No Docker or WSL is installed by native checks.' '原生预览版：支持只读检测。部分引擎仍需手动安装和启动。原生检测不会安装 Docker 或 WSL。')

# ---------- handlers (logic preserved from the original launcher) ----------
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
    $w.txtOut.Text = (T 'Running read-only checks...' '正在执行只读检测……')
    $profiles = @('', 'services.json', 'services.lmstudio.json', 'services.strata.json')
    $config = Join-Path (Join-Path $script:Root 'config') $profiles[$script:EngineIndex]
    $diag = & (Join-Path $script:Root 'scripts\diagnose.ps1') -ConfigPath $config
    $health = & (Join-Path $script:Root 'scripts\healthcheck.ps1') -ConfigPath $config
    $w.txtOut.Text = "Diagnostics:`r`n$diag`r`n`r`nAPI health:`r`n$health"
  } catch { $w.txtOut.Text = $_.Exception.Message }
  finally { $w.btnCheck.IsEnabled = $true }
})

$w.btnInstall.Add_Click({
  if ($script:EngineIndex -eq 0) {
    $w.txtOut.Text = (T 'Use the Classic deployment interface.' '请使用经典版部署界面。')
    return
  }
  try {
    $engine = @('', 'basalt', 'lmstudio', 'strata')[$script:EngineIndex]
    $script = Join-Path $script:Root 'scripts\install-engine.ps1'
    $plan = & $script -Engine $engine
    $w.txtOut.Text = ($plan | Format-List | Out-String)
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
      $w.txtOut.Text = (T 'Downloading and installing. Please wait...' '正在下载并安装，请稍候……')
      $w.txtOut.Text = (& $script -Engine $engine -DownloadDirectory $folder.SelectedPath -Install | Out-String)
    } finally { $folder.Dispose(); $w.btnInstall.IsEnabled = $true }
  } catch { $w.txtOut.Text = $_.Exception.Message }
})

$w.btnPlan.Add_Click({
  try {
    $engine = @('classic', 'basalt', 'lmstudio', 'strata')[$script:EngineIndex]
    $selected = @()
    foreach ($i in 0..($script:ComponentBoxes.Count - 1)) {
      if ($script:ComponentBoxes[$i].IsChecked) { $selected += $script:ComponentIds[$i] }
    }
    $plan = & (Join-Path $script:Root 'scripts\deploy-plan.ps1') -Engine $engine -Components $selected
    $w.txtOut.Text = ($plan | ConvertTo-Json -Depth 6)
  } catch { $w.txtOut.Text = $_.Exception.Message }
})

# ---------- snapshot / run ----------
if ($Snapshot) {
  $w.lstEngine.SelectedIndex = 1
  $script:EngineIndex = 1
  $w.txtOut.Text = @(
    'Diagnostics:',
    '  engine=basalt  config=config/services.json',
    '  api  http://127.0.0.1:8090  -> reachable',
    '',
    'API health:',
    '  /v1/models -> 200 (2 models)'
  ) -join "`r`n"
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