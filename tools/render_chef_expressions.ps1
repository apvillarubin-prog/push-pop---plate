# Bake transparent face patches registered to the existing 128-pixel chef atlas.
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot
$source = [Drawing.Bitmap]::new((Join-Path $root 'assets/characters/new_chef.png'))
$resource = [IO.File]::ReadAllText((Join-Path $root 'assets/characters/new_chef.tres'))
$patches = [Drawing.Bitmap]::new($source.Width, 3 * $source.Height)
$ink = [Drawing.ColorTranslator]::FromHtml('#451a21')
function Is-Light([Drawing.Color]$color) {
    return $color.A -gt 0 -and $color.R -gt 215 -and $color.G -gt 155 -and $color.B -gt 105
}
foreach ($frame in @(0..21) + @(30..37)) {
    $region = [regex]::Match($resource, ('id="frame' + $frame + '"\]\s*atlas = .*?\s*region = Rect2\((\d+), (\d+),'))
    $originX = [int]$region.Groups[1].Value
    $originY = [int]$region.Groups[2].Value
    $leftFacing = $frame -ge 14 -and $frame -le 21
    $mouth = @(foreach ($y in 91..97) {
        foreach ($x in 49..79) {
            if (Is-Light $source.GetPixel($originX+$x,$originY+$y)) { [Drawing.Point]::new($x,$y) }
        }
    })
    # A two-pixel head bob shifts eyes and mouth together in the walk cycle.
    $eyeTop = 85
    foreach ($y in 82..87) {
        $whiteCount = @(foreach ($x in 46..82) { if (Is-Light $source.GetPixel($originX+$x,$originY+$y)) { $x } }).Count
        if ($whiteCount -ge 5) { $eyeTop = $y; break }
    }
    $mouth = @($mouth | Where-Object { $_.Y -ge ($eyeTop + 7) })
    if ($mouth.Count -eq 0) { throw "Could not find the mouth in frame $frame" }
    $mouthX = ($mouth | Measure-Object X -Minimum -Maximum)
    $mouthY = ($mouth | Measure-Object Y -Minimum)
    $mouthFill = $source.GetPixel($originX+$mouthX.Minimum-1, $originY+$mouthY.Minimum)
    $neutralStart = [int][Math]::Floor(($mouthX.Minimum+$mouthX.Maximum)/2)-2
    for ($pose=0; $pose -lt 3; $pose++) {
        $sheetY = $originY + $pose * $source.Height
        foreach ($pixel in $mouth) { $patches.SetPixel($originX+$pixel.X,$sheetY+$pixel.Y,$mouthFill) }
        foreach ($x in $neutralStart..($neutralStart+4)) {
            $patches.SetPixel($originX+$x,$sheetY+$mouthY.Minimum+2,$ink)
        }
        if ($pose -eq 0) { continue }
        $eyeRuns = @()
        $startX = -1
        foreach ($x in 45..85) {
            if (Is-Light $source.GetPixel($originX+$x,$originY+$eyeTop+2)) {
                if ($startX -lt 0) { $startX = $x }
            } elseif ($startX -ge 0) {
                $eyeRuns += ,@($startX,($x-1))
                $startX = -1
            }
        }
        foreach ($eye in $eyeRuns) {
            if ($eye[1]-$eye[0] -lt 1) { continue }
            $from = $eye[0] - [int]$leftFacing * 2
            $to = $eye[1] + [int](-not $leftFacing) * 2
            $fill = $source.GetPixel($originX+$from,$originY+$eyeTop-1)
            $white = $source.GetPixel($originX+$eye[0],$originY+$eyeTop+2)
            for ($y=$eyeTop; $y -lt $eyeTop+7; $y++) {
                for ($x=$from; $x -le $to; $x++) {
                    $color = if ($pose -eq 1) {
                        if ($y -eq $eyeTop+4 -and $x -lt $to) { $ink } else { $fill }
                    } else {
                        if ($x -in @(($from+1),($from+2))) { $ink } else { $white }
                    }
                    $patches.SetPixel($originX+$x,$sheetY+$y,$color)
                }
            }
        }
    }
}
$patches.Save((Join-Path $root 'assets/characters/chef_expressions.png'),[Drawing.Imaging.ImageFormat]::Png)
$patches.Dispose()
$source.Dispose()
