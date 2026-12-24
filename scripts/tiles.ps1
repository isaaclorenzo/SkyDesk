# Iconos que pide el formato MSIX, a partir del icono de la aplicacion.
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force build/appx | Out-Null
$icon = [Drawing.Image]::FromFile((Resolve-Path build/icon.png))
foreach ($s in @('StoreLogo', 50, 50), @('Square44x44Logo', 44, 44), @('Square150x150Logo', 150, 150), @('Wide310x150Logo', 310, 150)) {
  $b = [Drawing.Bitmap]::new($s[1], $s[2])
  $g = [Drawing.Graphics]::FromImage($b)
  $g.InterpolationMode = 'HighQualityBicubic'
  $side = $s[2]
  $g.DrawImage($icon, [int](($s[1] - $side) / 2), 0, $side, $side)
  $g.Dispose()
  $b.Save("$PWD/build/appx/$($s[0]).png")
}
