<#
.SYNOPSIS
    Renders the M365 Toolbelt icon (assets\M365Toolbelt.ico + assets\logo.png) with WPF.
    The icon: a belt whose buckle is a terminal prompt ">_".
    Run with: powershell -STA -File build\New-AppIcon.ps1
#>
param([string]$OutDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'assets'))

Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase
New-Item -ItemType Directory -Force $OutDir | Out-Null

function C([string]$hex, [int]$a = 255) { $c = [System.Windows.Media.ColorConverter]::ConvertFromString($hex); [System.Windows.Media.Color]::FromArgb($a, $c.R, $c.G, $c.B) }
function B([string]$hex, [int]$a = 255) { New-Object System.Windows.Media.SolidColorBrush (C $hex $a) }
function Pt($x, $y) { New-Object System.Windows.Point $x, $y }
function Rc($x, $y, $w, $h) { New-Object System.Windows.Rect $x, $y, $w, $h }
function PenOf($brush, $t, $dash) {
    $p = New-Object System.Windows.Media.Pen $brush, $t
    $p.StartLineCap = 'Round'; $p.EndLineCap = 'Round'; $p.LineJoin = 'Round'; $p.DashCap = 'Round'
    if ($dash) { $p.DashStyle = New-Object System.Windows.Media.DashStyle -ArgumentList ([double[]]$dash), ([double]0) }
    $p
}
function Prompt($dc, $x, $y, $s, $brush, $t) {
    $pen = PenOf $brush $t
    $g = New-Object System.Windows.Media.StreamGeometry; $ctx = $g.Open()
    $ctx.BeginFigure((Pt $x $y), $false, $false)
    $ctx.LineTo((Pt ($x + 22 * $s) ($y + 18 * $s)), $true, $true)
    $ctx.LineTo((Pt $x ($y + 36 * $s)), $true, $true); $ctx.Close()
    $dc.DrawGeometry($null, $pen, $g)
    $dc.DrawLine($pen, (Pt ($x + 32 * $s) ($y + 36 * $s)), (Pt ($x + 60 * $s) ($y + 36 * $s)))
}

function New-IconBitmap([int]$Size) {
    $white = [System.Windows.Media.Brushes]::White
    $small = $Size -le 32
    $dv = New-Object System.Windows.Media.DrawingVisual
    $dc = $dv.RenderOpen()
    $dc.PushTransform((New-Object System.Windows.Media.ScaleTransform ($Size / 256), ($Size / 256)))

    # background: rounded square, cyan -> blue, soft highlight
    $bg = New-Object System.Windows.Media.LinearGradientBrush (C '#22D3EE'), (C '#2563EB'), (Pt 0 0), (Pt 1 1)
    $dc.DrawRoundedRectangle($bg, $null, (Rc 0 0 256 256), 58, 58)
    $hl = New-Object System.Windows.Media.LinearGradientBrush; $hl.StartPoint = Pt 0 0; $hl.EndPoint = Pt 0 1
    $hl.GradientStops.Add((New-Object System.Windows.Media.GradientStop (C '#FFFFFF' 55), 0))
    $hl.GradientStops.Add((New-Object System.Windows.Media.GradientStop (C '#FFFFFF' 0), 0.6))
    $dc.DrawRoundedRectangle($hl, $null, (Rc 0 0 256 256), 58, 58)

    $navy = B '#0F172A' 225
    if ($small) {
        # small sizes: thick strap + big buckle, no details
        $dc.DrawRectangle($navy, $null, (Rc 0 100 256 60))
        $dc.DrawRoundedRectangle((B '#0E7490'), (PenOf $white 18), (Rc 58 58 140 140), 28, 28)
        Prompt $dc 88 98 1.35 $white 20
    } else {
        $stitch = PenOf (B '#FFFFFF' 110) 3 @(0.1, 2.6)
        $dc.DrawRectangle($navy, $null, (Rc 0 104 256 52))
        $dc.DrawLine($stitch, (Pt 8 113), (Pt 248 113)); $dc.DrawLine($stitch, (Pt 8 147), (Pt 248 147))
        foreach ($x in 22, 44) { $dc.DrawEllipse((B '#FFFFFF' 150), $null, (Pt $x 130), 5, 5) }
        $dc.DrawRoundedRectangle((B '#0E7490'), (PenOf $white 12), (Rc 74 72 128 116), 24, 24)
        Prompt $dc 102 109 1.15 $white 13
        # wrench on the strap
        $ft = New-Object System.Windows.Media.FormattedText ([string][char]0xE90F), ([Globalization.CultureInfo]::InvariantCulture), 'LeftToRight', (New-Object System.Windows.Media.Typeface 'Segoe Fluent Icons, Segoe MDL2 Assets'), 30, (B '#FFFFFF' 210)
        $dc.PushTransform((New-Object System.Windows.Media.RotateTransform -20, 228, 130))
        $dc.DrawText($ft, (Pt (228 - $ft.Width / 2) (130 - $ft.Height / 2)))
        $dc.Pop()
    }
    $dc.Pop(); $dc.Close()
    $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap $Size, $Size, 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($dv)
    return $bmp
}

function ConvertTo-Png($bmp) {
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $ms = New-Object System.IO.MemoryStream
    $enc.Save($ms)
    return , $ms.ToArray()
}

# ICO with PNG-compressed frames
$sizes = 16, 24, 32, 48, 64, 128, 256
$frames = foreach ($sz in $sizes) { , (ConvertTo-Png (New-IconBitmap $sz)) }
$fs = [System.IO.File]::Create((Join-Path $OutDir 'M365Toolbelt.ico'))
$bw = New-Object System.IO.BinaryWriter $fs
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $sz = $sizes[$i]; $data = $frames[$i]
    $dim = if ($sz -ge 256) { 0 } else { $sz }
    $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
    $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$data.Length); $bw.Write([uint32]$offset)
    $offset += $data.Length
}
foreach ($data in $frames) { $bw.Write($data) }
$bw.Close()

[System.IO.File]::WriteAllBytes((Join-Path $OutDir 'logo.png'), (ConvertTo-Png (New-IconBitmap 512)))
Write-Host "Icon written to $OutDir"
