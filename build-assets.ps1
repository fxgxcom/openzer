# Builds the web icon set from the app's own brand logo, so the GitHub Pages
# site and the Android app can never drift apart.
#
# Input : assets/branding/logo.png   (1024x1024, transparent, black glyph)
# Output: site/logo.png              black glyph, transparent  (light UI)
#         site/logo-white.png        white glyph, transparent  (dark UI)
#         site/icon-512.png          rounded tile for the manifest / og:image
#         site/icon-192.png          rounded tile for the manifest
#         site/favicon-180.png       Apple touch icon
#         site/favicon-32.png        browser tab icon
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $here
$source = Join-Path $root 'assets/branding/logo.png'
if (-not (Test-Path $source)) { throw "Missing brand logo: $source" }

function Save-Png([System.Drawing.Bitmap]$bitmap, [string]$path) {
  $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
}

# High quality downscale that keeps the alpha channel.
function Resize-Image([System.Drawing.Image]$image, [int]$size) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $bmp.SetResolution(96, 96)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
  $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.Clear([System.Drawing.Color]::Transparent)
  $g.DrawImage($image, 0, 0, $size, $size)
  $g.Dispose()
  return $bmp
}

# White glyph on transparent, for the dark theme header.
function Invert-KeepAlpha([System.Drawing.Bitmap]$bitmap) {
  $out = New-Object System.Drawing.Bitmap($bitmap.Width, $bitmap.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  for ($y = 0; $y -lt $bitmap.Height; $y++) {
    for ($x = 0; $x -lt $bitmap.Width; $x++) {
      $p = $bitmap.GetPixel($x, $y)
      if ($p.A -gt 0) { $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($p.A, 255, 255, 255)) }
    }
  }
  return $out
}

# App-icon style tile: white rounded square with the black glyph inset, matching
# the adaptive icon background declared in the Android resources.
function New-IconTile([System.Drawing.Image]$logo, [int]$size) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $bmp.SetResolution(96, 96)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.Clear([System.Drawing.Color]::Transparent)

  $radius = [double]$size * 0.22
  $d = $radius * 2
  $rect = New-Object System.Drawing.RectangleF(0, 0, ($size - 1), ($size - 1))
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $path.AddArc($rect.X, $rect.Y, $d, $d, 180, 90)
  $path.AddArc(($rect.Right - $d), $rect.Y, $d, $d, 270, 90)
  $path.AddArc(($rect.Right - $d), ($rect.Bottom - $d), $d, $d, 0, 90)
  $path.AddArc($rect.X, ($rect.Bottom - $d), $d, $d, 90, 90)
  $path.CloseFigure()

  $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
  $g.FillPath($brush, $path)
  $g.SetClip($path)

  # The glyph sits slightly high optically, so it is nudged up by 1.5%.
  $glyph = [int]($size * 0.70)
  $offset = [int](($size - $glyph) / 2)
  $g.DrawImage($logo, $offset, $offset - [int]($size * 0.015), $glyph, $glyph)

  $brush.Dispose()
  $path.Dispose()
  $g.Dispose()
  return $bmp
}

$logo = [System.Drawing.Image]::FromFile($source)
try {
  $black = Resize-Image $logo 1024
  Save-Png $black (Join-Path $here 'logo.png')

  $white = Invert-KeepAlpha $black
  Save-Png $white (Join-Path $here 'logo-white.png')
  $white.Dispose()

  foreach ($spec in @(
      @{ name = 'icon-512.png';    size = 512 },
      @{ name = 'icon-192.png';    size = 192 },
      @{ name = 'favicon-180.png'; size = 180 },
      @{ name = 'favicon-32.png';  size = 32 }
    )) {
    $tile = New-IconTile $black $spec.size
    Save-Png $tile (Join-Path $here $spec.name)
    $tile.Dispose()
    Write-Output ("wrote {0} ({1}px)" -f $spec.name, $spec.size)
  }

  $black.Dispose()
} finally {
  $logo.Dispose()
}

Write-Output 'wrote logo.png, logo-white.png'
