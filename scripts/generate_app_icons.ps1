
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$projectRoot = Split-Path -Parent $PSScriptRoot
$sourceDirectory = Join-Path $projectRoot "assets/app_icons"
$resourceDirectory = Join-Path $projectRoot "android/app/src/main/res"

$densities = [ordered]@{
    "mipmap-mdpi"    = 48
    "mipmap-hdpi"    = 72
    "mipmap-xhdpi"   = 96
    "mipmap-xxhdpi"  = 144
    "mipmap-xxxhdpi" = 192
}

for ($i = 1; $i -le 8; $i++) {
    $id = $i.ToString("00")
    $sourcePath = Join-Path $sourceDirectory "moneta_$id.png"

    if (-not (Test-Path $sourcePath)) {
        throw "Source image not found: $sourcePath"
    }

    $sourceImage = [System.Drawing.Image]::FromFile($sourcePath)

    try {
        foreach ($density in $densities.Keys) {
            $size = $densities[$density]
            $outputDirectory = Join-Path $resourceDirectory $density

            if (-not (Test-Path $outputDirectory)) {
                New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
            }

            $outputPath = Join-Path $outputDirectory "ic_launcher_$id.png"

            $bitmap = New-Object System.Drawing.Bitmap($size, $size)
            $graphics = [System.Drawing.Graphics]::FromImage($bitmap)

            try {
                $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

                $graphics.DrawImage($sourceImage, 0, 0, $size, $size)

                $bitmap.Save(
                    $outputPath,
                    [System.Drawing.Imaging.ImageFormat]::Png
                )
            }
            finally {
                $graphics.Dispose()
                $bitmap.Dispose()
            }
        }
    }
    finally {
        $sourceImage.Dispose()
    }

    Write-Host "Generated icon $id" -ForegroundColor Green
}

Write-Host ""
Write-Host "Done: 8 icons in 5 resolutions." -ForegroundColor Green
