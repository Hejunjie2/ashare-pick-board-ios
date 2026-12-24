Add-Type -AssemblyName System.Drawing

$outDir = Join-Path $PSScriptRoot "..\XuanGu\Assets.xcassets\AppIcon.appiconset"
$outFile = Join-Path $outDir "icon-1024.png"

$size = 1024
$bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

# background: vertical navy gradient
$rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, [System.Drawing.Color]::FromArgb(255, 11, 18, 32), [System.Drawing.Color]::FromArgb(255, 22, 35, 60), 90)
$g.FillRectangle($bgBrush, $rect)

# faint grid
$gridPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(16, 255, 255, 255), 2)
foreach ($pos in 256, 512, 768) {
    $g.DrawLine($gridPen, $pos, 80, $pos, 944)
    $g.DrawLine($gridPen, 80, $pos, 944, $pos)
}

function New-RoundRect([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

$up = [System.Drawing.Color]::FromArgb(255, 242, 84, 75)
$gold = [System.Drawing.Color]::FromArgb(255, 245, 185, 66)
$wickPen = New-Object System.Drawing.Pen($up, 16)
$wickPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$wickPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$bodyBrush = New-Object System.Drawing.SolidBrush($up)

# candles: (centerX, wickTop, wickBottom, bodyTop, bodyBottom, bodyWidth)
$candles = @(
    @(220, 600, 830, 640, 790, 104),
    @(408, 450, 700, 490, 660, 104),
    @(596, 300, 530, 340, 490, 104),
    @(784, 150, 420, 190, 370, 104)
)
foreach ($c in $candles) {
    $cx = $c[0]; $wt = $c[1]; $wb = $c[2]; $bt = $c[3]; $bb = $c[4]; $bw = $c[5]
    $g.DrawLine($wickPen, $cx, $wt, $cx, $wb)
    $p = New-RoundRect ($cx - $bw / 2) $bt $bw ($bb - $bt) 20
    $g.FillPath($bodyBrush, $p)
    $p.Dispose()
}

# gold accent dot on top of the last candle
$goldBrush = New-Object System.Drawing.SolidBrush($gold)
$g.FillEllipse($goldBrush, 746, 60, 76, 76)

$bmp.Save($outFile, [System.Drawing.Imaging.ImageFormat]::Png)

$g.Dispose(); $bmp.Dispose()
$bgBrush.Dispose(); $gridPen.Dispose(); $wickPen.Dispose(); $bodyBrush.Dispose(); $goldBrush.Dispose()

Write-Output "Saved $outFile"
