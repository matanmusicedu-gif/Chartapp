param([string]$out)
Add-Type -AssemblyName System.Drawing
function New-Icon([int]$size, [bool]$rounded, [double]$k, [string]$file) {
  $bmp = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'; $g.CompositingQuality = 'HighQuality'
  $g.Clear([System.Drawing.Color]::Transparent)
  $s = $size / 120.0
  $bg = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 17, 17, 17))
  if ($rounded) {
    $r = 28 * $s * 2; $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc(0, 0, $r, $r, 180, 90); $p.AddArc($size - $r, 0, $r, $r, 270, 90)
    $p.AddArc($size - $r, $size - $r, $r, $r, 0, 90); $p.AddArc(0, $size - $r, $r, $r, 90, 90); $p.CloseFigure()
    $g.FillPath($bg, $p)
  } else { $g.FillRectangle($bg, 0, 0, $size, $size) }
  $g.TranslateTransform(60 * $s, 60 * $s); $g.ScaleTransform($k * $s, $k * $s); $g.TranslateTransform(-60, -60)
  $white = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 14
  $white.StartCap = 'Round'; $white.EndCap = 'Round'
  $amberC = [System.Drawing.Color]::FromArgb(255, 255, 176, 0)
  $amber = New-Object System.Drawing.Pen $amberC, 14
  $amber.StartCap = 'Round'; $amber.EndCap = 'Round'
  $g.DrawArc($white, 24, 28, 64, 64, 45, 270)
  $g.FillEllipse((New-Object System.Drawing.SolidBrush $amberC), 47, 51, 18, 18)
  $g.DrawLine($amber, 98, 28, 98, 92)
  $g.Dispose()
  $bmp.Save((Join-Path $out $file), [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}
New-Icon 192 $true 1.0 'icon-192.png'
New-Icon 512 $true 1.0 'icon-512.png'
New-Icon 512 $false 0.8 'icon-maskable-512.png'
New-Icon 180 $false 1.0 'apple-touch-icon.png'
'done'
