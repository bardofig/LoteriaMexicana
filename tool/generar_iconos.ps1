Add-Type -AssemblyName System.Drawing

$src = "C:\Users\bardo\.gemini\antigravity-ide\brain\9c48a0e0-d02c-4693-96ff-7b5ae70f7261\loteria_app_icon_1792012035067.jpg"
Copy-Item $src "e:\Flutter\Proyectos\LoteriaMexicana\assets\images\app_logo.png" -Force

$img = [System.Drawing.Image]::FromFile($src)

$sizes = @{
    "android\app\src\main\res\mipmap-mdpi\ic_launcher.png" = 48
    "android\app\src\main\res\mipmap-hdpi\ic_launcher.png" = 72
    "android\app\src\main\res\mipmap-xhdpi\ic_launcher.png" = 96
    "android\app\src\main\res\mipmap-xxhdpi\ic_launcher.png" = 144
    "android\app\src\main\res\mipmap-xxxhdpi\ic_launcher.png" = 192
}

foreach ($key in $sizes.Keys) {
    $dest = "e:\Flutter\Proyectos\LoteriaMexicana\" + $key
    $sz = $sizes[$key]
    $bmp = New-Object System.Drawing.Bitmap($sz, $sz)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawImage($img, 0, 0, $sz, $sz)
    $g.Dispose()
    $bmp.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Generado icono: $dest ($sz x $sz)"
}
$img.Dispose()
Write-Host "Todos los iconos generados con éxito."
