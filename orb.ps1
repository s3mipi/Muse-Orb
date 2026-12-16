Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$window = New-Object System.Windows.Window
$window.Width = 76
$window.Height = 74
$window.WindowStyle = 'None'
$window.AllowsTransparency = $true
$window.Background = [System.Windows.Media.Brushes]::Transparent
$window.Topmost = $true
$window.ShowInTaskbar = $false
$window.ResizeMode = 'NoResize'
$screen = [System.Windows.SystemParameters]::WorkArea
$window.Left = ($screen.Width - 76) / 2
$window.Top = 10

$img = New-Object System.Windows.Controls.Image
$bitmap = New-Object System.Windows.Media.Imaging.BitmapImage
$bitmap.BeginInit()
$iconPath = Join-Path $PSScriptRoot 'muse-icon.png'
if (-not (Test-Path $iconPath)) { $iconPath = Join-Path $env:USERPROFILE 'muse-skydive\muse-icon.png' }
$bitmap.UriSource = New-Object System.Uri($iconPath)
$bitmap.CacheOption = 'OnLoad'
$bitmap.EndInit()
$img.Source = $bitmap
$img.Stretch = 'Uniform'
[System.Windows.Media.RenderOptions]::SetBitmapScalingMode($img,'HighQuality')
$window.Content = $img

$scale = New-Object System.Windows.Media.ScaleTransform(1,1)
$img.RenderTransform = $scale
$img.RenderTransformOrigin = New-Object System.Windows.Point(0.5,0.5)
$ease = New-Object System.Windows.Media.Animation.SineEase
$ease.EasingMode = 'EaseInOut'
$anim = New-Object System.Windows.Media.Animation.DoubleAnimation
$anim.From = 1.0
$anim.To = 0.75
$anim.Duration = [System.Windows.Duration]::new([TimeSpan]::FromSeconds(1.4))
$anim.AutoReverse = $true
$anim.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
$anim.EasingFunction = $ease
$scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty,$anim)
$scale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty,$anim)


$menu = New-Object System.Windows.Controls.ContextMenu
$talk = New-Object System.Windows.Controls.MenuItem; $talk.Header = 'Talk to Muse'
$talk.Add_Click({ Start-Process 'C:\Program Files\Google\Chrome\Application\chrome.exe' -ArgumentList '--app=https://muse.ai','--window-size=430,680' })
$desk = New-Object System.Windows.Controls.MenuItem; $desk.Header = 'Open my desktop'
$desk.Add_Click({ Start-Process 'C:\Program Files\Google\Chrome\Application\chrome.exe' -ArgumentList 'http://localhost:8080/guacamole/' })
$quit = New-Object System.Windows.Controls.MenuItem; $quit.Header = 'Close orb'
$quit.Add_Click({ $window.Close() })
[void]$menu.Items.Add($talk); [void]$menu.Items.Add($desk); [void]$menu.Items.Add($quit)
$window.ContextMenu = $menu

$script:downPos = $null
$window.Add_MouseLeftButtonDown({
  $script:downPos = [System.Windows.Forms.Cursor]::Position
  try { $window.DragMove() } catch {}
})
$window.Add_MouseLeftButtonUp({
  $now = [System.Windows.Forms.Cursor]::Position
  if ($script:downPos -and ([Math]::Abs($now.X-$script:downPos.X) + [Math]::Abs($now.Y-$script:downPos.Y) -le 4)) {
    Start-Process 'C:\Program Files\Google\Chrome\Application\chrome.exe' -ArgumentList '--app=https://muse.ai','--window-size=430,680'
  }
})
Add-Type -AssemblyName System.Windows.Forms

$app = New-Object System.Windows.Application
[void]$app.Run($window)
