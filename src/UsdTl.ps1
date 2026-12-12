# Yeni sürüm çıkarırken yalnızca bu satırı değiştirin.
$Version = '1.0.0'
Add-Type -AssemblyName PresentationFramework, System.Windows.Forms, System.Drawing
$new = $false
$mutex = New-Object Threading.Mutex($true, 'VanaTL', [ref]$new)
if (-not $new) { [Windows.MessageBox]::Show('VanaTL zaten açık. Saatin yanındaki simgeye bakın.', 'VanaTL') | Out-Null; exit }
# Pencere gizli PowerShell'de açıldığı için beklenmeyen hataları görünür yap.
trap { [Windows.MessageBox]::Show("Uygulama açılamadı: $($_.Exception.Message)", 'VanaTL') | Out-Null; exit 1 }
$Port = 8080
$js = Get-Content "$PSScriptRoot\etiket.js" -Raw -Encoding UTF8
$dir = "$env:APPDATA\UsdTl"; $cfg = "$dir\ayar.json"
$inv = [Globalization.CultureInfo]::InvariantCulture
$script:rate = 0.0; $script:on = $true; $script:auto = $true
if (Test-Path $cfg) { $c = Get-Content $cfg -Raw | ConvertFrom-Json; $script:rate = [double]$c.rate; $script:on = [bool]$c.on; if ($null -ne $c.auto) { $script:auto = [bool]$c.auto } }
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

function Save-Config {
    New-Item $dir -ItemType Directory -Force | Out-Null
    @{ rate = $script:rate; on = $script:on; auto = $script:auto } | ConvertTo-Json | Set-Content $cfg
}

# Önce TCMB, olmazsa yedek kaynak. Gerçek hata nedenleri hata.log dosyasına yazılır.
function Get-TcmbRate {
    $r = Invoke-WebRequest 'https://www.tcmb.gov.tr/kurlar/today.xml' -UseBasicParsing -TimeoutSec 5 -UserAgent 'Mozilla/5.0'
    $r.RawContentStream.Position = 0
    $xml = New-Object Xml; $xml.Load($r.RawContentStream)
    $usd = $xml.SelectSingleNode("/Tarih_Date/Currency[@CurrencyCode='USD']")
    @{ rate = [double]::Parse($usd.ForexSelling, $inv); text = "TCMB satış kuru, bülten: $($xml.DocumentElement.Tarih)" }
}
function Get-BackupRate {
    $r = Invoke-RestMethod 'https://api.frankfurter.dev/v2/rate/USD/TRY' -TimeoutSec 5 -UserAgent 'Mozilla/5.0'
    @{ rate = [double]$r.rate; text = "Yedek kaynak (Frankfurter), tarih: $($r.date)" }
}
function Update-Rate {
    if (-not $script:auto) { $info.Foreground = '#8F9BAA'; $info.Text = 'Kur elle giriliyor.'; return }
    foreach ($source in 'Get-TcmbRate', 'Get-BackupRate') {
        try {
            $k = & $source
            if ($k.rate -le 0) { throw 'Geçersiz kur' }
            $script:rate = $k.rate; Save-Config
            $box.Text = $k.rate.ToString($inv).Replace('.', ',')
            $info.Foreground = '#8F9BAA'; $info.Text = $k.text
            $rateTimer.Interval = [TimeSpan]::FromMinutes(30)
            return
        } catch {
            New-Item $dir -ItemType Directory -Force | Out-Null
            Add-Content "$dir\hata.log" "$(Get-Date -Format s) $source : $($_.Exception.Message)" -Encoding UTF8
        }
    }
    $info.Foreground = '#FF7A6B'
    $info.Text = 'Kur alınamadı! İnternet bağlantınızı kontrol edin; GoodbyeDPI gibi bir araç açıksa kapatın. 1 dakikada bir yeniden denenecek.'
    $rateTimer.Interval = [TimeSpan]::FromMinutes(1)  # bağlantı gelince hemen toparlansın
}

# Portu gerçekten Steam mi dinliyor? Başka bir programa kod gönderme.
function Test-SteamPort {
    $c = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    $c -and (Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue).ProcessName -eq 'steamwebhelper'
}

function Send-Script($wsUrl, $code) {
    $ws = New-Object Net.WebSockets.ClientWebSocket
    $cts = New-Object Threading.CancellationTokenSource 1500
    try {
        $ws.ConnectAsync([Uri]$wsUrl, $cts.Token).GetAwaiter().GetResult() | Out-Null
        $msg = @{ id = 1; method = 'Runtime.evaluate'; params = @{ expression = $code } } | ConvertTo-Json -Depth 4 -Compress
        $bytes = [Text.Encoding]::UTF8.GetBytes($msg)
        $ws.SendAsync((New-Object ArraySegment[byte] (,$bytes)), 'Text', $true, $cts.Token).GetAwaiter().GetResult() | Out-Null
        $buf = New-Object byte[] 8192
        do { $r = $ws.ReceiveAsync((New-Object ArraySegment[byte] (,$buf)), $cts.Token).GetAwaiter().GetResult() } until ($r.EndOfMessage)
    } finally { $ws.Dispose(); $cts.Dispose() }
}

function Update-Store([bool]$enabled) {
    if (-not (Test-SteamPort)) { return 'Steam bağlantısı yok. "Steam''i başlat" düğmesine basın.' }
    try {
        $list = Invoke-RestMethod "http://127.0.0.1:$Port/json" -TimeoutSec 2
        $code = $js.Replace('__RATE__', $script:rate.ToString($inv)).Replace('__ON__', "$enabled".ToLower())
        $n = 0
        foreach ($t in $list) {
            if ($t.url -like 'https://store.steampowered.com/*' -and $t.webSocketDebuggerUrl -match '^ws://(127\.0\.0\.1|localhost)[:/]') {
                Send-Script $t.webSocketDebuggerUrl $code; $n++
            }
        }
        if ($script:rate -le 0) { 'Bağlandı. Kuru yazıp Kaydet''e basın.' }
        elseif ($n) { 'Bağlandı, mağaza izleniyor.' } else { 'Bağlandı. Steam''de Mağaza sekmesini açın.' }
    } catch { "Bağlantı hatası: $($_.Exception.Message)" }
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
  Title="VanaTL" WindowStyle="None" Width="380" SizeToContent="Height" ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen" Background="#171A21" FontFamily="Segoe UI" FontSize="14" Foreground="#E6EEF3" UseLayoutRounding="True">
 <Window.Resources>
  <Style TargetType="Button">
   <Setter Property="Background" Value="#66C0F4"/><Setter Property="Foreground" Value="#0E1A26"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Height" Value="42"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6" BorderThickness="2" BorderBrush="Transparent"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <ControlTemplate.Triggers>
     <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger>
     <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="White"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="CheckBox">
   <Setter Property="Foreground" Value="#E6EEF3"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,7"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
    <DockPanel Background="Transparent">
     <Border x:Name="track" DockPanel.Dock="Right" Width="42" Height="22" CornerRadius="11" Background="#3A4556" BorderThickness="1" BorderBrush="Transparent">
      <Ellipse x:Name="knob" Width="14" Height="14" Fill="White" HorizontalAlignment="Left" Margin="3,0"/></Border>
     <ContentPresenter VerticalAlignment="Center"/>
    </DockPanel>
    <ControlTemplate.Triggers>
     <Trigger Property="IsChecked" Value="True"><Setter TargetName="track" Property="Background" Value="#2F89BC"/><Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/></Trigger>
     <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="track" Property="BorderBrush" Value="White"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Chrome" TargetType="Button">
   <Setter Property="Width" Value="46"/><Setter Property="Height" Value="34"/><Setter Property="Foreground" Value="#C7D5E0"/><Setter Property="Background" Value="Transparent"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border x:Name="b" Background="{TemplateBinding Background}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <ControlTemplate.Triggers>
     <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#3A4556"/></Trigger>
     <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Background" Value="#3A4556"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 </Window.Resources>
 <Border BorderBrush="#2F89BC" BorderThickness="1"><StackPanel>
 <DockPanel x:Name="bar" Background="#1B2838">
  <Button x:Name="close" DockPanel.Dock="Right" Style="{StaticResource Chrome}" Content="✕" ToolTip="Kapat"/>
  <Button x:Name="min" DockPanel.Dock="Right" Style="{StaticResource Chrome}" Content="—" ToolTip="Saatin yanına küçült"/>
  <TextBlock Text="₺  VanaTL" Margin="14,0" VerticalAlignment="Center" FontWeight="SemiBold" Foreground="#66C0F4"/>
 </DockPanel>
 <StackPanel Margin="20">
  <Border Background="#1F2836" CornerRadius="10" Padding="18,14">
   <StackPanel>
    <TextBlock Text="1 ABD doları" Foreground="#8F9BAA"/>
    <DockPanel Margin="0,2">
     <TextBlock DockPanel.Dock="Right" Text="TL" FontSize="22" Foreground="#66C0F4" VerticalAlignment="Bottom" Margin="8,0,0,8"/>
     <TextBox x:Name="box" FontSize="40" FontWeight="Light" Background="Transparent" Foreground="White" CaretBrush="White" BorderThickness="0,0,0,2" BorderBrush="Transparent"/>
    </DockPanel>
    <TextBlock x:Name="info" FontSize="12" Foreground="#8F9BAA" TextWrapping="Wrap" Margin="0,8,0,0"/>
   </StackPanel>
  </Border>
  <StackPanel Margin="2,12">
   <CheckBox x:Name="check" Content="Mağazada TL etiketleri"/>
   <CheckBox x:Name="autoBox" Content="Kuru otomatik güncelle"/>
  </StackPanel>
  <Button x:Name="save" Content="Kuru kaydet" Margin="0,0,0,8" Background="#A9D8F5"/>
  <Button x:Name="start" Content="Steam'i başlat"/>
  <DockPanel Margin="2,14,0,0">
   <Ellipse x:Name="dot" Width="8" Height="8" Fill="#8F9BAA" VerticalAlignment="Top" Margin="0,5,8,0"/>
   <TextBlock x:Name="status" FontSize="12" TextWrapping="Wrap" Text="Kontrol ediliyor..."/>
  </DockPanel>
 <TextBlock x:Name="ver" HorizontalAlignment="Right" FontSize="11" Foreground="#8F9BAA" Margin="0,10,0,0"/>
 </StackPanel>
 </StackPanel></Border>
</Window>
'@
$form = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
foreach ($name in 'box','bar','min','close','info','check','autoBox','save','start','dot','status') { Set-Variable $name $form.FindName($name) }

function Sync-Manual {
    $box.IsReadOnly = $script:auto
    $box.BorderBrush = $(if ($script:auto) { 'Transparent' } else { '#66C0F4' })
    $save.Visibility = $(if ($script:auto) { 'Collapsed' } else { 'Visible' })
}
function Show-Status($text) {
    $status.Text = $text
    $dot.Fill = $(if ($text -like 'Bağlandı*') { '#A4D007' } else { '#E8B34B' })
}

$check.IsChecked = $script:on; $autoBox.IsChecked = $script:auto
if ($script:rate -gt 0) { $box.Text = $script:rate.ToString($inv).Replace('.', ',') }
Sync-Manual
$form.FindName('ver').Text = "Sürüm $Version"

$save.Add_Click({
    $v = 0.0
    if (-not [double]::TryParse($box.Text.Trim().Replace(',', '.'), 'AllowDecimalPoint', $inv, [ref]$v) -or $v -le 0) { $info.Foreground = '#FF7A6B'; $info.Text = 'Kuru sayı olarak yazın, ör. 40,25'; return }
    $script:rate = $v; Save-Config
    $info.Foreground = '#8F9BAA'; $info.Text = 'Kur kaydedildi.'
    Show-Status (Update-Store $script:on)
})
$check.Add_Click({ $script:on = [bool]$check.IsChecked; Save-Config; Show-Status (Update-Store $script:on) })
$autoBox.Add_Click({ $script:auto = [bool]$autoBox.IsChecked; Sync-Manual; Save-Config; Update-Rate })

$start.Add_Click({
    $exe = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamExe
    if (-not $exe) { $status.Text = 'Steam kurulumu bulunamadı.'; return }
    if (Get-Process steam -ErrorAction SilentlyContinue) {
        if ([Windows.MessageBox]::Show('Steam kapatılıp yeniden açılacak. Açık oyun veya indirme varsa etkilenir. Devam edilsin mi?', 'VanaTL', 'YesNo') -ne 'Yes') { return }
        Start-Process $exe '-shutdown'
        $status.Text = 'Steam kapatılıyor...'; $form.Dispatcher.Invoke([action]{}, 'Render')
        for ($i = 0; $i -lt 60 -and (Get-Process steam -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 500 }
        if (Get-Process steam -ErrorAction SilentlyContinue) { $status.Text = 'Steam kapanmadı. Elle kapatıp tekrar deneyin.'; return }
    }
    Start-Process $exe '-cef-enable-debugging'
    $status.Text = 'Steam açılıyor...'
})

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({ $timer.Stop(); Show-Status (Update-Store $script:on); $timer.Start() })
$timer.Start()
# Açılışta ve 30 dakikada bir kuru yenile.
$rateTimer = New-Object Windows.Threading.DispatcherTimer
$rateTimer.Interval = [TimeSpan]::FromMinutes(30)
$rateTimer.Add_Tick({ Update-Rate })
$rateTimer.Start()
$form.Add_ContentRendered({ Update-Rate })
$form.Add_Closing({ $timer.Stop(); $rateTimer.Stop(); $null = Update-Store $false })

# Saatin yanındaki simge.
$bmp = New-Object Drawing.Bitmap 32, 32
$g = [Drawing.Graphics]::FromImage($bmp)
$g.Clear([Drawing.Color]::FromArgb(27, 40, 56))
$g.DrawString([string][char]0x20BA, (New-Object Drawing.Font 'Segoe UI', 18, ([Drawing.FontStyle]::Bold)), [Drawing.Brushes]::DeepSkyBlue, 2, -2)
$g.Dispose()
$tray = New-Object Windows.Forms.NotifyIcon
$tray.Icon = [Drawing.Icon]::FromHandle($bmp.GetHicon())
if (Test-Path "$PSScriptRoot\vana.ico") { $tray.Icon = New-Object Drawing.Icon("$PSScriptRoot\vana.ico", 32, 32) }
$tray.Text = 'VanaTL'; $tray.Visible = $true
$open = { $form.Show(); $form.WindowState = 'Normal'; [void]$form.Activate() }
$tray.Add_MouseClick({ if ($_.Button -eq 'Left') { & $open } })
$menu = New-Object Windows.Forms.ContextMenuStrip
$menu.Items.Add('Aç').Add_Click($open)
$menu.Items.Add('Çıkış').Add_Click({ $form.Close() })
$tray.ContextMenuStrip = $menu

$bar.Add_MouseLeftButtonDown({ $form.DragMove() })
$min.Add_Click({ $form.Hide() })
$close.Add_Click({ $form.Close() })
$form.Add_Closed({ $tray.Visible = $false; $tray.Dispose(); $form.Dispatcher.InvokeShutdown() })
# Show + Run: gizlenen pencere uygulamayı kapatmasın diye ShowDialog kullanılmıyor.
$form.Show()
[Windows.Threading.Dispatcher]::Run()
