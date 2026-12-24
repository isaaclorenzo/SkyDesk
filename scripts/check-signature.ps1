# Comprueba la firma y que diria Control inteligente de aplicaciones (Smart App Control) de cada version de SkyDesk.
# Usa la politica de ejemplo que Microsoft incluye en Windows, en modo auditoria: no bloquea nada, solo registra.
# Parte 1: la politica tal cual. Parte 2: la misma, como si nuestro certificado fuera de una autoridad reconocida;
# demuestra que no falta nada mas (instalador, piezas internas, desinstalador, paquete MSIX).
# Pensado para una maquina desechable de GitHub Actions; no ejecutar en un PC personal.
# Uso: -App carpeta -Portable carpeta -Installer archivo    o bien    -Msix archivo -Cert archivo.cer -Identity nombre
param([string]$App, [string]$Portable, [string]$Installer, [string]$Msix, [string]$Cert, [string]$Identity, [string]$Report = 'test-results/firma.md')
$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { throw 'Este script solo debe ejecutarse en GitHub Actions' }
New-Item -ItemType Directory -Force (Split-Path $Report) | Out-Null
$lines = [System.Collections.ArrayList]::new()
function Say($t) { [void]$lines.Add($t); Write-Host $t }

$bad = @()
if ($App) {
  $bins = Get-ChildItem $App -Recurse -Include *.exe, *.dll, *.node
  $bad = @($bins | Where-Object { -not (Get-AuthenticodeSignature $_).SignerCertificate })
  $signer = (Get-AuthenticodeSignature (Join-Path $App 'SkyDesk.exe')).SignerCertificate
  Say "$($bins.Count) binarios, $($bad.Count) sin firma. Firmado por $($signer.Subject), emitido por $($signer.Issuer)."
  $bad | ForEach-Object { Say "  sin firma: $($_.Name)" }
  $Cert = "$env:TEMP\propio.cer"
  [IO.File]::WriteAllBytes($Cert, $signer.Export('Cert'))
}

$src = "$env:windir\schemas\CodeIntegrity\ExamplePolicies\SmartAppControl.xml"
if (-not (Test-Path $src)) { throw 'Esta version de Windows no incluye la politica de Smart App Control' }
# Servicio que consulta la reputacion en la nube de Microsoft, y registro de lo que contesta.
Start-Process appidtel.exe start -Wait -NoNewWindow
reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control\CI' /v TestFlags /t REG_DWORD /d 0x100 /f | Out-Null

$active = $null
function Use-Policy($cer) {
  $xml = "$env:TEMP\sac.xml"
  [xml]$p = Get-Content $src
  # Esta regla reserva la politica para el propio Windows; sin quitarla no se puede aplicar a mano.
  @($p.SiPolicy.Rules.Rule | Where-Object { $_.Option -eq 'Enabled:Conditional Windows Lockdown Policy' }) | ForEach-Object { [void]$p.SiPolicy.Rules.RemoveChild($_) }
  $p.Save($xml)
  Set-RuleOption -FilePath $xml -Option 3   # auditoria
  Set-RuleOption -FilePath $xml -Option 6   # politica sin firmar
  if ($cer) { Add-SignerRule -FilePath $xml -CertificatePath $cer -User }
  $guid = (Set-CIPolicyIdInfo -FilePath $xml -PolicyName 'SkyDesk prueba SAC' -ResetPolicyID) -replace '.*(\{.*\}).*', '$1'
  $cip = "$env:TEMP\$guid.cip"
  [void](ConvertFrom-CIPolicy $xml $cip)
  if ($script:active) { Write-Host (CiTool.exe --remove-policy $script:active -json) }
  Write-Host (CiTool.exe --update-policy $cip -json)
  $script:active = $guid
  Start-Sleep 4
}
function Measure-Load($label, [scriptblock]$do) {
  $t = Get-Date
  try { & $do | Out-Host } catch { Write-Host "  error: $_" }
  Start-Sleep 2
  $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; StartTime = $t } -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 3076, 3077 })
  $files = @($ev | ForEach-Object { if ($_.Message -match 'attempted to load ([^\r\n]+?\.(exe|dll|node|tmp))') { $Matches[1] -replace '^.*\\((ns\w+\.tmp\\)?[^\\]+)$', '$1' } else { $_.Message } } | Sort-Object -Unique)
  Say "$label`: $(if ($ev.Count) { "RECHAZADO ($($files -join ', '))" } else { 'permitido' })"
  # Ruta completa y proceso que lo cargo, para distinguir lo nuestro de lo que ya trae la maquina.
  $ev | ForEach-Object { ($_.Message -split "[\r\n]")[0] } | Sort-Object -Unique | Select-Object -First 8 | ForEach-Object { Write-Host "    $_" }
  return $ev.Count
}
function Test-Exe($path, $label) {
  Measure-Load $label {
    $env:SKYDESK_DATA = Join-Path $env:TEMP ([guid]::NewGuid())
    $proc = Start-Process $path -PassThru
    Start-Sleep 7
    Get-Process | Where-Object { $_.Id -eq $proc.Id -or $_.ProcessName -eq 'SkyDesk' } | Stop-Process -Force -ErrorAction SilentlyContinue
    $env:SKYDESK_DATA = $null
  }
}
# Un programa recien compilado debe quedar rechazado y uno firmado por una autoridad reconocida, permitido.
function New-Probe {
  $f = "$env:TEMP\p$(Get-Random).exe"
  Add-Type -TypeDefinition "public class P$(Get-Random) { public static void Main() { System.Threading.Thread.Sleep(3000); } }" -OutputAssembly $f -OutputType ConsoleApplication
  $f
}

Say '1. Con la politica de Windows tal cual:'
$store = @(([xml](Get-Content $src)).SiPolicy.Signers.Signer | Where-Object { $_.Name -match 'Market|Store' } | ForEach-Object { $_.Name })
Say "Firmas de Microsoft Store admitidas por la politica: $(if ($store) { $store -join ', ' } else { 'ninguna' })"
Use-Policy $null
$no = Test-Exe (New-Probe) 'Control 1, programa nuevo sin firma'
$yes = Test-Exe (Get-Command node.exe).Source 'Control 2, Node.js con firma reconocida'
$zip = "$env:ProgramFiles\7-Zip\7zG.exe"
if (Test-Path $zip) { [void](Test-Exe $zip 'Control 3, 7-Zip, muy conocido, sin firma') }
if ($App) { [void](Test-Exe (Join-Path $App 'SkyDesk.exe') 'SkyDesk con firma') }
if ($Portable) { [void](Test-Exe (Join-Path $Portable 'SkyDesk.exe') 'SkyDesk portatil') }
$pkg = if ($Msix) { Get-AppxPackage -Name $Identity }
$pkgExe = if ($pkg) { (Get-ChildItem $pkg.InstallLocation -Recurse -Filter SkyDesk.exe | Select-Object -First 1).FullName }
if ($pkg) { [void](Measure-Load 'Paquete MSIX' { node test/e2e/packaged.js $pkgExe $pkg.PackageFamilyName }) }

Say '2. Como si el certificado fuera de una autoridad reconocida:'
Use-Policy $Cert
$no2 = Test-Exe (New-Probe) 'Control, programa nuevo sin firma'
$left = 0
if ($Installer) {
  # Con ventana, como lo haria una persona: carga mas piezas que la instalacion silenciosa. Al acabar abre SkyDesk.
  $install = {
    $setup = Start-Process $Installer -PassThru
    if (-not $setup.WaitForExit(90000)) { $setup.Kill(); throw 'El instalador no termino' }
    Start-Sleep 6
    $open = @(Get-Process SkyDesk -ErrorAction SilentlyContinue)
    "Codigo $($setup.ExitCode); SkyDesk abierto al terminar: $($open.Count -gt 0)"
    $open | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep 2
  }
  # Esta maquina trae 7-Zip, y Windows carga su extension del Explorador (sin firma) dentro de otros programas.
  # Se mide con ella, solo para verlo, y sin ella, que es lo que cuenta.
  $ext = @(Get-ChildItem "$env:ProgramFiles\7-Zip\7-zip*.dll" -ErrorAction SilentlyContinue)
  if ($ext) { [void](Measure-Load 'Instalar, con la extension de 7-Zip de la maquina' $install); $ext | Rename-Item -NewName { "$($_.Name).fuera" } }
  $left += Measure-Load 'Instalar' $install
  $exe = Get-ChildItem "$env:LOCALAPPDATA\Programs" -Recurse -Filter SkyDesk.exe | Select-Object -First 1
  $left += Measure-Load 'Usar el programa instalado' { node test/e2e/packaged.js $exe.FullName }
  $left += Measure-Load 'Desinstalar' { Start-Process (Get-Item "$($exe.DirectoryName)\Uninstall*.exe") '/S' -Wait; Start-Sleep 6 }
}
if ($Msix) {
  if (-not $pkg) { throw 'El paquete MSIX no esta instalado' }
  $left += Measure-Load 'Paquete MSIX' { node test/e2e/packaged.js $pkgExe $pkg.PackageFamilyName }
}

$valid = $no -and $no2 -and -not $yes
Say "La prueba $(if ($valid) { 'es valida' } else { 'NO es valida: un control no dio lo esperado' })."
$lines | Set-Content $Report -Encoding utf8
if ($env:GITHUB_STEP_SUMMARY) { $lines | ForEach-Object { "- $_" } | Add-Content $env:GITHUB_STEP_SUMMARY -Encoding utf8 }
if (-not $valid -or $bad.Count -or $left) { exit 1 }
exit 0
