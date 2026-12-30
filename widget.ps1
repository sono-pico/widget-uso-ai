# Widget sul desktop: consumo di Claude, Codex e Gemini. Sta dietro alle finestre, si sposta e si ridimensiona.
$ErrorActionPreference = 'Stop'
$nuovo = $false
$mutex = New-Object Threading.Mutex($true, 'UsoClaudeCodeWidget', [ref]$nuovo)
if (-not $nuovo) { exit }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml
Add-Type -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Windows; using System.Windows.Interop;
public static class Sfondo {
  [StructLayout(LayoutKind.Sequential)] struct WP { public IntPtr h, dopo; public int x, y, cx, cy; public uint f; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string c, string t);
  [DllImport("user32.dll", EntryPoint="SetWindowLongPtrW")] static extern IntPtr SetLong(IntPtr h, int i, IntPtr v);
  [DllImport("user32.dll", EntryPoint="GetWindowLongPtrW")] static extern IntPtr GetLong(IntPtr h, int i);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr d, int x, int y, int cx, int cy, uint f);
  // Tiene il widget sotto alle altre finestre e legato al desktop, cosi' resta anche con Windows+D.
  public static void Aggancia(Window w) {
    IntPtr h = new WindowInteropHelper(w).Handle;
    SetLong(h, -20, (IntPtr)(GetLong(h, -20).ToInt64() | 0x80));
    SetLong(h, -8, FindWindow("Progman", null));
    HwndSource.FromHwnd(h).AddHook(Hook);
    SetWindowPos(h, (IntPtr)1, 0, 0, 0, 0, 0x0213);
  }
  static IntPtr Hook(IntPtr h, int m, IntPtr a, IntPtr l, ref bool ok) {
    if (m == 0x46) { WP p = (WP)Marshal.PtrToStructure(l, typeof(WP)); p.dopo = (IntPtr)1; p.f = (p.f & ~4u) | 0x200; Marshal.StructureToPtr(p, l, false); }
    return IntPtr.Zero;
  }
}
"@
[Windows.Media.Animation.Timeline]::DesiredFrameRateProperty.OverrideMetadata([Windows.Media.Animation.Timeline], (New-Object Windows.FrameworkPropertyMetadata([Nullable[int]]24)))

$W0 = 400; $H0 = 566   # misure di base: il resto si scala
[xml]$x = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Widget Uso Claude Code" Width="$W0" Height="$H0" WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" ShowActivated="False" ResizeMode="NoResize" FontFamily="Bahnschrift, Segoe UI" Foreground="#F6F1EB">
 <Window.Resources>
  <Style x:Key="Et" TargetType="TextBlock"><Setter Property="FontSize" Value="13"/><Setter Property="Foreground" Value="#B5ACA3"/></Style>
  <Style x:Key="Nu" TargetType="TextBlock"><Setter Property="FontSize" Value="30"/><Setter Property="FontWeight" Value="Bold"/></Style>
  <Style x:Key="Me" TargetType="TextBlock"><Setter Property="FontSize" Value="20"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Margin" Value="0,0,0,9"/></Style>
  <Style x:Key="Ri" TargetType="Border"><Setter Property="Background" Value="#12110F"/><Setter Property="CornerRadius" Value="9"/><Setter Property="Padding" Value="13,9,8,6"/></Style>
 </Window.Resources>
 <Grid>
 <Viewbox Stretch="Uniform">
 <Border Width="$W0" Height="$H0" CornerRadius="16" Background="#F51E1C19" BorderBrush="#4A463E" BorderThickness="1" Padding="17,15,17,8">
  <Grid>
   <Grid.RowDefinitions><RowDefinition Height="30"/><RowDefinition Height="42"/><RowDefinition Height="232"/><RowDefinition Height="*"/><RowDefinition Height="30"/></Grid.RowDefinitions>
   <TextBlock Text="Uso delle AI" FontSize="19" FontWeight="Bold" VerticalAlignment="Center"/>
   <Border Background="#12110F" CornerRadius="8" Padding="3" HorizontalAlignment="Right"><StackPanel x:Name="Periodi" Orientation="Horizontal"/></Border>
   <Border Grid.Row="1" Background="#12110F" CornerRadius="8" Padding="3" Height="30"><UniformGrid x:Name="App" Rows="1"/></Border>
   <Grid Grid.Row="2">
    <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="8"/><ColumnDefinition/></Grid.ColumnDefinitions>
    <Grid.RowDefinitions><RowDefinition/><RowDefinition Height="8"/><RowDefinition/><RowDefinition Height="8"/><RowDefinition/></Grid.RowDefinitions>
    <Border Style="{StaticResource Ri}"><StackPanel><TextBlock Style="{StaticResource Et}" Text="Token"/><TextBlock x:Name="Tok" Style="{StaticResource Nu}"/></StackPanel></Border>
    <Border Style="{StaticResource Ri}" Grid.Column="2"><StackPanel><TextBlock x:Name="ScrittiEt" Style="{StaticResource Et}"/><TextBlock x:Name="Scritti" Style="{StaticResource Nu}"/></StackPanel></Border>
    <Border Style="{StaticResource Ri}" Grid.Row="2"><StackPanel><TextBlock Style="{StaticResource Et}" Text="Messaggi"/><TextBlock x:Name="Msg" Style="{StaticResource Nu}"/></StackPanel></Border>
    <Border Style="{StaticResource Ri}" Grid.Row="2" Grid.Column="2"><StackPanel><TextBlock Style="{StaticResource Et}" x:Name="AttiviEt"/>
     <TextBlock Style="{StaticResource Nu}"><Run x:Name="Attivi"/><Run x:Name="Su" FontSize="15" FontWeight="Normal" Foreground="#B5ACA3"/></TextBlock></StackPanel></Border>
    <Border Style="{StaticResource Ri}" Grid.Row="4" Grid.ColumnSpan="3"><Grid><StackPanel><TextBlock Style="{StaticResource Et}" Text="Spesa stimata a prezzo API"/><TextBlock x:Name="Spesa" Style="{StaticResource Nu}"/></StackPanel>
     <TextBlock Style="{StaticResource Et}" FontSize="12" Text="Con l'abbonamento&#10;paghi solo il canone" TextAlignment="Right" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,6,3"/></Grid></Border>
   </Grid>
   <Canvas x:Name="Cal" Grid.Row="3" Margin="0,14,0,0" Width="135" HorizontalAlignment="Left"/>
   <StackPanel Grid.Row="3" Margin="160,12,0,0">
    <TextBlock Style="{StaticResource Et}" Text="Serie in corso"/><TextBlock x:Name="Serie" Style="{StaticResource Me}"/>
    <TextBlock Style="{StaticResource Et}" Text="Serie migliore"/><TextBlock x:Name="Record" Style="{StaticResource Me}"/>
    <TextBlock Style="{StaticResource Et}" Text="Giorno più intenso"/><TextBlock x:Name="Top" Style="{StaticResource Me}"/>
   </StackPanel>
   <TextBlock x:Name="Nota" Grid.Row="4" Style="{StaticResource Et}" FontSize="12" VerticalAlignment="Center"/>
   <Canvas x:Name="C" Grid.Row="4" Height="30"/>
  </Grid>
 </Border>
 </Viewbox>
 <Thumb x:Name="Presa" Width="26" Height="26" HorizontalAlignment="Right" VerticalAlignment="Bottom" Cursor="SizeNWSE" ToolTip="Trascina per ingrandire o rimpicciolire">
  <Thumb.Template><ControlTemplate TargetType="Thumb"><Grid Background="#01000000"><Path Data="M 19,9 L 9,19 M 19,14 L 14,19" Stroke="#B5ACA3" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Grid></ControlTemplate></Thumb.Template>
 </Thumb>
 </Grid>
</Window>
"@
$w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
$n = @{}; 'Periodi','App','Tok','ScrittiEt','Scritti','Msg','Spesa','AttiviEt','Attivi','Su','Cal','Serie','Record','Top','Nota','C','Presa' | ForEach-Object { $n[$_] = $w.FindName($_) }
$qui = $PSScriptRoot
$json = Join-Path $qui 'riepilogo.json'
$posFile = Join-Path $env:LOCALAPPDATA 'UsoClaudeCode-posizione.txt'   # sinistra;alto;scala;ai;periodo
$it = [Globalization.CultureInfo]::GetCultureInfo('it-IT')
$script:letto = [datetime]::MinValue; $script:dati = $null; $script:celle = @(); $script:scala = 1.0; $script:ai = 'tutti'; $script:per = 'p30'; $script:giorno = ''
$script:da = @(0.0, 0.0, 0.0, 0.0, 0.0); $script:a = @(0.0, 0.0, 0.0, 0.0, 0.0); $script:passo = 1.0

function Get-Breve([double]$v) {
  if ($v -ge 1e9) { ($v / 1e9).ToString('0.0', $it) + ' Mrd' } elseif ($v -ge 1e8) { ($v / 1e6).ToString('0', $it) + ' Mln' } elseif ($v -ge 1e6) { ($v / 1e6).ToString('0.0', $it) + ' Mln' }
  elseif ($v -ge 1e4) { ($v / 1e3).ToString('0', $it) + ' mila' } else { $v.ToString('0', $it) }
}
function Get-Soldi([double]$v) { $v.ToString($(if ($v -ge 100) { '#,0' } else { '0.00' }), $it) + ' $' }
function Get-Giorni($v) { "$v " + $(if ($v -eq 1) { 'giorno' } else { 'giorni' }) }
function New-Pennello($c) { New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($c)) }
function New-Pezzo($canvas, $px, $py, $l, $a, $c) {
  $r = New-Object Windows.Shapes.Rectangle; $r.Width = $l; $r.Height = $a; $r.Fill = New-Pennello $c
  [Windows.Controls.Canvas]::SetLeft($r, $px); [Windows.Controls.Canvas]::SetTop($r, $py); [void]$canvas.Children.Add($r); $r
}
function New-Anim($da, $a, $sec) { New-Object Windows.Media.Animation.DoubleAnimation($da, $a, (New-Object Windows.Duration ([TimeSpan]::FromSeconds($sec)))) }
function Save-Stato {
  $c = [Globalization.CultureInfo]::InvariantCulture
  [IO.File]::WriteAllText($posFile, ([int]$w.Left, [int]$w.Top, $script:scala.ToString('0.000', $c), $script:ai, $script:per -join ';'))
}
function Set-Scala([double]$s) {
  $script:scala = [Math]::Max(0.5, [Math]::Min(2.5, $s)); $w.Width = $W0 * $script:scala; $w.Height = $H0 * $script:scala
}

# Pulsanti per AI e periodo
$script:tasti = @()
function Add-Tasto($dove, $testo, $tipo, $valore) {
  $b = New-Object Windows.Controls.Border -Property @{ CornerRadius = 6; Cursor = 'Hand'; Padding = '10,3,10,3'; Background = [Windows.Media.Brushes]::Transparent; Tag = "$tipo|$valore" }
  $b.Child = New-Object Windows.Controls.TextBlock -Property @{ Text = $testo; FontSize = 13; HorizontalAlignment = 'Center'; VerticalAlignment = 'Center' }
  $b.Add_MouseLeftButtonDown({ param($s, $e)
    $e.Handled = $true; $p = $s.Tag.Split('|')
    if ($p[0] -eq 'ai') { $script:ai = $p[1] } else { $script:per = $p[1]; $script:giorno = '' }
    Show-Dati; Save-Stato
  })
  [void]$dove.Children.Add($b); $script:tasti += $b
}
Add-Tasto $n.Periodi 'Oggi' 'per' 'p1'; Add-Tasto $n.Periodi '7g' 'per' 'p7'; Add-Tasto $n.Periodi '30g' 'per' 'p30'; Add-Tasto $n.Periodi 'Tutto' 'per' 'tutto'
Add-Tasto $n.App 'Tutte' 'ai' 'tutti'; Add-Tasto $n.App 'Claude' 'ai' 'claude'; Add-Tasto $n.App 'Codex' 'ai' 'codex'; Add-Tasto $n.App 'Gemini' 'ai' 'gemini'

function Start-Onda {
  $i = 0
  foreach ($c in $script:celle) {
    $a = New-Anim 0.2 1 0.45; $a.BeginTime = [TimeSpan]::FromMilliseconds(70 * ([Math]::Floor($i / 7) + $i % 7))
    $a.EasingFunction = New-Object Windows.Media.Animation.BackEase -Property @{ Amplitude = 0.4; EasingMode = 'EaseOut' }
    $c.RenderTransform.BeginAnimation([Windows.Media.ScaleTransform]::ScaleXProperty, $a)
    $c.RenderTransform.BeginAnimation([Windows.Media.ScaleTransform]::ScaleYProperty, $a); $i++
  }
}
function Set-Numeri {
  $u = 1 - [Math]::Pow(1 - $script:passo, 3)
  $v = 0..4 | ForEach-Object { $script:da[$_] + ($script:a[$_] - $script:da[$_]) * $u }
  $n.Tok.Text = Get-Breve $v[0]; $n.Scritti.Text = Get-Breve $v[1]; $n.Msg.Text = ([Math]::Round($v[2])).ToString('#,0', $it); $n.Spesa.Text = Get-Soldi $v[4]
  if ($script:conta3) { $n.Attivi.Text = "$([Math]::Round($v[3]))" }
}
function Show-Dati([switch]$SenzaOnda) {
  foreach ($b in $script:tasti) {
    $p = $b.Tag.Split('|'); $si = $p[1] -eq $(if ($p[0] -eq 'ai') { $script:ai } elseif ($script:giorno) { '' } else { $script:per })
    $b.Background = $(if ($si) { New-Pennello '#3B3732' } else { [Windows.Media.Brushes]::Transparent }); $b.Child.Foreground = New-Pennello $(if ($si) { '#F6F1EB' } else { '#B5ACA3' })
  }
  if (-not $script:dati) { return }
  $d = $script:dati.($script:ai); $q = $d.($script:per); $t = $q
  # Un giorno scelto nella griglia vince sul periodo
  $sel = $(if ($script:giorno) { $d.griglia | Where-Object { $_.d -eq $script:giorno } })
  if ($script:giorno -and -not $sel) { $script:giorno = '' }
  if ($sel) { $t = [pscustomobject]@{ token = $sel.t; scritti = $sel.o; messaggi = $sel.m; spesa = $sel.c; attivi = 0 } }
  $uno = $(if ($sel) { $sel.d } elseif ($script:per -eq 'p1') { @($d.griglia)[-1].d } else { '' })
  if ($uno -or $script:per -eq 'p1') { $q = $d.tutto }
  $script:conta3 = -not $uno
  $n.ScrittiEt.Text = 'Scritti ' + @{ tutti = 'dalle AI'; claude = 'da Claude'; codex = 'da Codex'; gemini = 'da Gemini' }[$script:ai]
  $u = 1 - [Math]::Pow(1 - $script:passo, 3)
  $script:da = @(0..4 | ForEach-Object { $script:da[$_] + ($script:a[$_] - $script:da[$_]) * $u })
  $script:a = @([double]$t.token, [double]$t.scritti, [double]$t.messaggi, [double]$t.attivi, [double]$t.spesa); $script:passo = 0.0; $conta.Start()
  if ($uno) { $g1 = [datetime]$uno; $n.AttiviEt.Text = $(if ($uno -eq @($d.griglia)[-1].d) { 'Oggi' } else { $g1.ToString('dddd', $it).Substring(0, 1).ToUpper() + $g1.ToString('dddd', $it).Substring(1) }); $n.Attivi.Text = $g1.ToString('d MMM', $it); $n.Su.Text = '' }
  else { $n.AttiviEt.Text = 'Giorni attivi'; $n.Su.Text = " di $($q.su)" }
  $n.Serie.Text = Get-Giorni $d.serie; $n.Record.Text = Get-Giorni $d.record
  $n.Top.Text = $(if ($q.top) { ([datetime]$q.top).ToString('d MMMM', $it) } else { 'Nessuno' })
  $n.Nota.Text = $(if ($d.tutto.su -eq 0) { 'Nessuna chat salvata su questo PC' } else { '' }); $n.C.Visibility = $(if ($d.tutto.su -eq 0) { 'Hidden' } else { 'Visible' })
  $n.Cal.Children.Clear(); $script:celle = @(); $i = 0
  $mx = [Math]::Max(1, ($d.griglia | Measure-Object t -Maximum).Maximum); $ultimo = @($d.griglia).Count - 1
  foreach ($g in $d.griglia) {
    $l = $(if ($g.t -gt 0) { [Math]::Min(4, [Math]::Ceiling(4 * [Math]::Sqrt($g.t / $mx))) } else { 0 })
    $r = New-Pezzo $n.Cal (27 * [Math]::Floor($i / 7)) (27 * ($i % 7)) 22 22 @('#2D2B28', '#643B26', '#A35A33', '#DE7B45', '#FFA868')[$l]
    $r.RadiusX = 5; $r.RadiusY = 5; $r.RenderTransformOrigin = '0.5,0.5'; $r.RenderTransform = New-Object Windows.Media.ScaleTransform 1, 1
    $r.Tag = $g.d; $r.Cursor = 'Hand'
    if ($g.d -eq $script:giorno) { $r.Stroke = New-Pennello '#FFFFFF'; $r.StrokeThickness = 2.6 }
    elseif ($i -eq $ultimo) { $r.Stroke = New-Pennello $(if ($script:giorno) { '#8A837A' } else { '#F6F1EB' }); $r.StrokeThickness = 1.6 }
    # Clic su un giorno: mostra i suoi numeri. Secondo clic: torna al periodo.
    $r.Add_MouseLeftButtonDown({ param($s, $e) $e.Handled = $true; $script:giorno = $(if ($script:giorno -eq $s.Tag) { '' } else { $s.Tag }); Show-Dati -SenzaOnda })
    $r.ToolTip = ([datetime]$g.d).ToString('dddd d MMMM', $it) + ': ' + (Get-Breve $g.t) + ' token, ' + (Get-Soldi $g.c); $script:celle += $r; $i++
  }
  if (-not $SenzaOnda) { Start-Onda }
}
function Update-Dati {
  if (-not (Test-Path -LiteralPath $json)) { return }
  $t = (Get-Item -LiteralPath $json).LastWriteTime
  if ($t -eq $script:letto) { return }
  $script:dati = [IO.File]::ReadAllText($json) | ConvertFrom-Json; $script:letto = $t; Show-Dati
}

# I numeri scorrono fino al valore nuovo
$conta = New-Object Windows.Threading.DispatcherTimer; $conta.Interval = [TimeSpan]::FromMilliseconds(40)
$conta.Add_Tick({ $script:passo = [Math]::Min(1.0, $script:passo + 0.04); Set-Numeri; if ($script:passo -ge 1) { $conta.Stop() } })

# L'omino: cammina avanti e indietro, salta e sbatte gli occhi
$om = New-Object Windows.Controls.Canvas; [void]$n.C.Children.Add($om)
$gambeA = @(); $gambeB = @(); $p = 3; $col = '#F09A78'
foreach ($g in 2, 6) { $gambeA += New-Pezzo $om ($g * $p) (6 * $p) $p (2 * $p) $col }
foreach ($g in 3, 7) { $gambeB += New-Pezzo $om ($g * $p) (6 * $p) $p (2 * $p) $col }
[void](New-Pezzo $om $p 0 (8 * $p) (6 * $p) $col)
[void](New-Pezzo $om 0 (2 * $p) (10 * $p) (2 * $p) $col)
$occhi = @((New-Pezzo $om (3 * $p) (1.5 * $p) $p (1.6 * $p) '#141011'), (New-Pezzo $om (6 * $p) (1.5 * $p) $p (1.6 * $p) '#141011'))
$mossa = New-Object Windows.Media.TranslateTransform; $om.RenderTransform = $mossa
$sempre = [Windows.Media.Animation.RepeatBehavior]::Forever
$giro = New-Anim 0 310 16; $giro.AutoReverse = $true; $giro.RepeatBehavior = $sempre
$mossa.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $giro)
function New-Passi($coppie, $durata) {
  $k = New-Object Windows.Media.Animation.DoubleAnimationUsingKeyFrames; $k.Duration = New-Object Windows.Duration ([TimeSpan]::FromSeconds($durata)); $k.RepeatBehavior = $sempre
  foreach ($c in $coppie) { $f = New-Object ("Windows.Media.Animation.$($c[2])DoubleKeyFrame"); $f.Value = $c[1]; $f.KeyTime = [Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromSeconds($c[0])); [void]$k.KeyFrames.Add($f) }
  $k
}
$mossa.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, (New-Passi @(@(0,6,'Discrete'),@(4,6,'Linear'),@(4.22,-6,'Linear'),@(4.44,6,'Linear'),@(4.6,0,'Linear'),@(4.76,6,'Linear')) 6))
foreach ($g in $gambeA) { $g.BeginAnimation([Windows.FrameworkElement]::HeightProperty, (New-Passi @(@(0,6,'Discrete'),@(0.2,3,'Discrete')) 0.4)) }
foreach ($g in $gambeB) { $g.BeginAnimation([Windows.FrameworkElement]::HeightProperty, (New-Passi @(@(0,3,'Discrete'),@(0.2,6,'Discrete')) 0.4)) }
foreach ($o in $occhi) { $o.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Passi @(@(0,1,'Discrete'),@(3,0,'Discrete'),@(3.15,1,'Discrete')) 3.6)) }

function Set-Angolo { $a = [Windows.SystemParameters]::WorkArea; $w.Left = $a.Right - $w.Width - 16; $w.Top = $a.Bottom - $w.Height - 16 }
function Start-Lettura { Start-Process node -ArgumentList "`"$qui\genera.mjs`"" -WindowStyle Hidden }
function Open-Dashboard { Start-Process wscript.exe -ArgumentList "`"$qui\Dashboard.vbs`"" }

# Posto e misura di partenza
function Set-Posto { Set-Scala 0.867; Set-Angolo }
$w.WindowStartupLocation = 'Manual'; Set-Posto
if (Test-Path -LiteralPath $posFile) {
  try {
    $q = [IO.File]::ReadAllText($posFile).Trim().Split(';'); $S = [Windows.SystemParameters]
    if ($q.Count -ge 5) {
      Set-Scala ([double]::Parse($q[2], [Globalization.CultureInfo]::InvariantCulture))
      if ($q[3] -in 'tutti','claude','codex','gemini') { $script:ai = $q[3] }
      if ($q[4] -in 'p1','p7','p30','tutto') { $script:per = $q[4] }
    }
    # Torna dov'era solo se l'angolo in alto a sinistra e' ancora dentro un monitor
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $pt = New-Object Drawing.Point ([int]$q[0] + 40), ([int]$q[1] + 40)
    if ([Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.Contains($pt) }) { $w.Left = [double]$q[0]; $w.Top = [double]$q[1] } else { Set-Angolo }
  } catch {}
}
$w.Add_SourceInitialized({ [Sfondo]::Aggancia($w) })
$w.Add_MouseLeftButtonDown({ param($s, $e)
  if ($e.ClickCount -eq 2) { Open-Dashboard; return }
  $l0 = $w.Left; $t0 = $w.Top; $w.DragMove()
  if ($w.Left -ne $l0 -or $w.Top -ne $t0) { Save-Stato }
})
# La misura resta bloccata finche' non si spunta "Cambia misura" nel menu (a ogni avvio e' di nuovo bloccata)
$script:sblocco = $false; $n.Presa.Visibility = 'Collapsed'
$n.Presa.Add_DragDelta({ param($s, $e) Set-Scala ($script:scala + [Math]::Max($e.HorizontalChange / $W0, $e.VerticalChange / $H0)) })
$n.Presa.Add_DragCompleted({ Save-Stato })
$salva = New-Object Windows.Threading.DispatcherTimer; $salva.Interval = [TimeSpan]::FromMilliseconds(600); $salva.Add_Tick({ $salva.Stop(); Save-Stato })
$w.Add_MouseWheel({ param($s, $e) if (-not $script:sblocco) { return }; Set-Scala ($script:scala * $(if ($e.Delta -gt 0) { 1.06 } else { 1 / 1.06 })); $salva.Stop(); $salva.Start() })
$menu = New-Object Windows.Controls.ContextMenu
function Add-Voce($nome, $azione) { $v = New-Object Windows.Controls.MenuItem; $v.Header = $nome; $v.Add_Click($azione); [void]$menu.Items.Add($v) }
Add-Voce 'Apri la dashboard completa' { Open-Dashboard }
Add-Voce 'Aggiorna adesso' { Start-Lettura }
$cambia = New-Object Windows.Controls.MenuItem -Property @{ Header = 'Cambia misura (rotella o angolo)'; IsCheckable = $true }
$cambia.Add_Click({ $script:sblocco = $cambia.IsChecked; $n.Presa.Visibility = $(if ($script:sblocco) { 'Visible' } else { 'Collapsed' }) }); [void]$menu.Items.Add($cambia)
Add-Voce 'Rimetti al suo posto' { Set-Posto; Save-Stato }
Add-Voce 'Chiudi il widget' { $w.Close() }
$w.ContextMenu = $menu

$leggi = New-Object Windows.Threading.DispatcherTimer; $leggi.Interval = [TimeSpan]::FromMinutes(15); $leggi.Add_Tick({ Start-Lettura }); $leggi.Start()
$guarda = New-Object Windows.Threading.DispatcherTimer; $guarda.Interval = [TimeSpan]::FromSeconds(5); $guarda.Add_Tick({ try { Update-Dati } catch {} }); $guarda.Start()
$onda = New-Object Windows.Threading.DispatcherTimer; $onda.Interval = [TimeSpan]::FromSeconds(20); $onda.Add_Tick({ Start-Onda }); $onda.Start()
$w.Add_Loaded({ try { Update-Dati } catch {}; Start-Lettura })
[void]$w.ShowDialog()
