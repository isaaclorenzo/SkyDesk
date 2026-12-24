# Comprueba la firma y que diria Control inteligente de aplicaciones (Smart App Control) de cada version de SkyDesk.
# Usa la politica de ejemplo que Microsoft incluye en Windows, en modo auditoria: no bloquea nada, solo registra.
# Pensado para una maquina desechable de GitHub Actions; no ejecutar en un PC personal.
param([Parameter(Mandatory)][string]$App, [Parameter(Mandatory)][string]$Portable, [string]$Report = 'test-results/firma.md')
$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { throw 'Este script solo debe ejecutarse en GitHub Actions' }
New-Item -ItemType Directory -Force (Split-Path $Report) | Out-Null
$lines = [System.Collections.ArrayList]::new()
function Say($t) { [void]$lines.Add($t); Write-Host $t }

$bins = Get-ChildItem $App -Recurse -Include *.exe, *.dll, *.node
$bad = @($bins | Where-Object { -not (Get-AuthenticodeSignature $_).SignerCertificate })
$main = Get-AuthenticodeSignature (Join-Path $App 'SkyDesk.exe')
Say "Instalador: $($bins.Count) binarios, $($bad.Count) sin firma. SkyDesk.exe: $($main.Status), firmado por $($main.SignerCertificate.Subject), emitido por $($main.SignerCertificate.Issuer)."
$bad | ForEach-Object { Say "  sin firma: $($_.Name)" }

$src = "$env:windir\schemas\CodeIntegrity\ExamplePolicies\SmartAppControl.xml"
if (-not (Test-Path $src)) { Say 'Esta version de Windows no incluye la politica de Smart App Control: no se pudo comprobar.'; $lines | Set-Content $Report -Encoding utf8; exit 1 }
$xml = "$env:TEMP\sac.xml"
[xml]$p = Get-Content $src
# Esta regla reserva la politica para el propio Windows; sin quitarla no se puede aplicar a mano.
@($p.SiPolicy.Rules.Rule | Where-Object { $_.Option -eq 'Enabled:Conditional Windows Lockdown Policy' }) | ForEach-Object { [void]$p.SiPolicy.Rules.RemoveChild($_) }
$p.Save($xml)
Set-RuleOption -FilePath $xml -Option 3   # auditoria
Set-RuleOption -FilePath $xml -Option 6   # politica sin firmar
Say "Reglas: $((([xml](Get-Content $xml)).SiPolicy.Rules.Rule.Option) -join '; ')"
$guid = (Set-CIPolicyIdInfo -FilePath $xml -PolicyName 'SkyDesk prueba SAC' -ResetPolicyID) -replace '.*(\{.*\}).*', '$1'
$cip = "$env:TEMP\$guid.cip"
[void](ConvertFrom-CIPolicy $xml $cip)
# Servicio que consulta la reputacion en la nube de Microsoft, y registro de lo que contesta.
Start-Process appidtel.exe start -Wait -NoNewWindow
reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control\CI' /v TestFlags /t REG_DWORD /d 0x100 /f | Out-Null
Write-Host (CiTool.exe --update-policy $cip -json)
Start-Sleep 5

function Test-Exe($path, $label) {
  $t = Get-Date
  $env:SKYDESK_DATA = Join-Path $env:TEMP ([guid]::NewGuid())
  $proc = $null
  try { $proc = Start-Process $path -PassThru } catch { Write-Host "  no arranca: $_" }
  Start-Sleep 9
  if ($proc) { Get-Process | Where-Object { $_.Id -eq $proc.Id -or $_.ProcessName -eq 'SkyDesk' } | Stop-Process -Force -ErrorAction SilentlyContinue }
  $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; StartTime = $t } -ErrorAction SilentlyContinue)
  $names = { param($id) @($ev | Where-Object { $_.Id -in $id } | ForEach-Object { if ($_.Message -match 'attempted to load ([^\r\n]+?\.(exe|dll|node))') { Split-Path $Matches[1] -Leaf } } | Sort-Object -Unique) }
  $block = @($ev | Where-Object { $_.Id -in 3076, 3077 })
  Write-Host "  [$label] sucesos: $(($ev | Group-Object Id | ForEach-Object { "$($_.Name)x$($_.Count)" }) -join ' ')"
  $block | Select-Object -First 6 | ForEach-Object { Write-Host "    $($_.Message -replace '\s+', ' ')" }
  $ev | Where-Object { $_.Id -in 3090, 3091, 3092 } | Select-Object -First 3 | ForEach-Object { Write-Host "    $($_.Id): $($_.Message -replace '\s+', ' ')" }
  $r = [pscustomobject]@{ Blocked = $block.Count; Files = (& $names (3076, 3077)) }
  Say "$label`: $(if ($r.Blocked) { "RECHAZADO ($($r.Files -join ', '))" } else { 'permitido' })"
  return $r
}
# Controles: un programa recien compilado debe quedar rechazado y uno firmado por una autoridad reconocida, permitido.
$probe = "$env:TEMP\sinfirma.exe"
Add-Type -TypeDefinition 'public class P { public static void Main() { System.Threading.Thread.Sleep(3000); } }' -OutputAssembly $probe -OutputType ConsoleApplication
$no = Test-Exe $probe 'Control 1, programa nuevo sin firma'
$yes = Test-Exe (Get-Command node.exe).Source 'Control 2, Node.js con firma reconocida'
$zip = "$env:ProgramFiles\7-Zip\7zG.exe"
if (Test-Path $zip) { [void](Test-Exe $zip "Control 3, 7-Zip, muy conocido, firma $((Get-AuthenticodeSignature $zip).Status)") }
[void](Test-Exe (Join-Path $App 'SkyDesk.exe') 'SkyDesk con firma')
[void](Test-Exe (Join-Path $Portable 'SkyDesk.exe') 'SkyDesk portatil')
$valid = $no.Blocked -and -not $yes.Blocked
Say "La prueba $(if ($valid) { 'es valida' } else { 'NO es valida: un control no dio lo esperado' })."
$lines | Set-Content $Report -Encoding utf8
if ($env:GITHUB_STEP_SUMMARY) { $lines | ForEach-Object { "- $_" } | Add-Content $env:GITHUB_STEP_SUMMARY -Encoding utf8 }
if (-not $valid -or $bad.Count) { exit 1 }
exit 0
