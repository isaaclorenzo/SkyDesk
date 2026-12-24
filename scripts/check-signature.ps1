# Comprueba la firma y que diria Control inteligente de aplicaciones (Smart App Control) de cada version de SkyDesk.
# Usa la politica de ejemplo que Microsoft incluye en Windows, en modo auditoria: no bloquea nada, solo registra.
# Parte 1: la politica tal cual. Parte 2: la misma, como si nuestro certificado fuera de una autoridad reconocida;
# demuestra que no falta nada mas (instalador, piezas internas, desinstalador, paquete MSIX).
# Pensado para una maquina desechable de GitHub Actions; no ejecutar en un PC personal.
param([Parameter(Mandatory)][string]$App, [Parameter(Mandatory)][string]$Portable, [Parameter(Mandatory)][string]$Installer, [Parameter(Mandatory)][string]$Msix, [string]$Report = 'test-results/firma.md')
$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { throw 'Este script solo debe ejecutarse en GitHub Actions' }
New-Item -ItemType Directory -Force (Split-Path $Report) | Out-Null
$lines = [System.Collections.ArrayList]::new()
function Say($t) { [void]$lines.Add($t); Write-Host $t }

$bins = Get-ChildItem $App -Recurse -Include *.exe, *.dll, *.node
$bad = @($bins | Where-Object { -not (Get-AuthenticodeSignature $_).SignerCertificate })
$cert = (Get-AuthenticodeSignature (Join-Path $App 'SkyDesk.exe')).SignerCertificate
Say "$($bins.Count) binarios, $($bad.Count) sin firma. Firmado por $($cert.Subject), emitido por $($cert.Issuer)."
$bad | ForEach-Object { Say "  sin firma: $($_.Name)" }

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
[void](Test-Exe (Join-Path $App 'SkyDesk.exe') 'SkyDesk con firma')
[void](Test-Exe (Join-Path $Portable 'SkyDesk.exe') 'SkyDesk portatil')

Say '2. Como si el certificado fuera de una autoridad reconocida:'
$cer = "$env:TEMP\propio.cer"
[IO.File]::WriteAllBytes($cer, $cert.Export('Cert'))
Use-Policy $cer
$no2 = Test-Exe (New-Probe) 'Control, programa nuevo sin firma'
$find = { Get-ChildItem "$env:LOCALAPPDATA\Programs" -Recurse -Filter SkyDesk.exe -ErrorAction SilentlyContinue | Select-Object -First 1 }
$i1 = Measure-Load 'Instalar' { Start-Process $Installer /S -Wait }
$exe = & $find
$i2 = Measure-Load 'Usar el programa instalado' { node test/e2e/packaged.js $exe.FullName }
$i3 = Measure-Load 'Desinstalar' { Start-Process (Get-Item "$($exe.DirectoryName)\Uninstall*.exe") '/S' -Wait; Start-Sleep 6 }
Import-Certificate $cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople | Out-Null
Import-Certificate $cer -CertStoreLocation Cert:\LocalMachine\Root | Out-Null
$m1 = Measure-Load 'Instalar el paquete MSIX' { Add-AppxPackage $Msix }
$pkg = Get-AppxPackage -Name isaaclorenzo.SkyDesk
$m2 = if ($pkg) { Measure-Load 'Usar el paquete MSIX' { node test/e2e/packaged.js (Get-ChildItem $pkg.InstallLocation -Recurse -Filter SkyDesk.exe | Select-Object -First 1).FullName $pkg.PackageFamilyName } } else { Say 'El paquete MSIX no se instalo'; 1 }

$valid = $no -and $no2 -and -not $yes
Say "La prueba $(if ($valid) { 'es valida' } else { 'NO es valida: un control no dio lo esperado' })."
$lines | Set-Content $Report -Encoding utf8
if ($env:GITHUB_STEP_SUMMARY) { $lines | ForEach-Object { "- $_" } | Add-Content $env:GITHUB_STEP_SUMMARY -Encoding utf8 }
if (-not $valid -or $bad.Count -or $m1 -or $m2 -or $i1 -or $i2 -or $i3) { exit 1 }
exit 0
