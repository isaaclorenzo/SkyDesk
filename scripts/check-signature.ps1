# Comprueba la firma y que diria Control inteligente de aplicaciones (Smart App Control) del ejecutable.
# Usa la politica de ejemplo que Microsoft incluye en Windows, en modo auditoria: no bloquea nada, solo registra.
# Pensado para una maquina desechable de GitHub Actions; no ejecutar en un PC personal.
param([Parameter(Mandatory)][string]$App, [string]$Report = 'test-results/firma.md')
$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { throw 'Este script solo debe ejecutarse en GitHub Actions' }
New-Item -ItemType Directory -Force (Split-Path $Report) | Out-Null
$lines = @()
$bins = Get-ChildItem $App -Recurse -Include *.exe, *.dll, *.node
$bad = @($bins | Where-Object { -not (Get-AuthenticodeSignature $_).SignerCertificate })
$main = Get-AuthenticodeSignature (Join-Path $App 'SkyDesk.exe')
$lines += "Binarios: $($bins.Count). Sin firma: $($bad.Count)."
$lines += "SkyDesk.exe: $($main.Status). Firmante: $($main.SignerCertificate.Subject). Emisor: $($main.SignerCertificate.Issuer)."
$bad | ForEach-Object { $lines += "  sin firma: $($_.Name)" }

$src = "$env:windir\schemas\CodeIntegrity\ExamplePolicies\SmartAppControl.xml"
if (-not (Test-Path $src)) { $lines += 'Esta version de Windows no incluye la politica de Smart App Control: no se pudo comprobar.'; $lines | Tee-Object $Report; exit 1 }
$xml = "$env:TEMP\sac.xml"
Copy-Item $src $xml
[xml]$p = Get-Content $xml
# Esta regla reserva la politica para el propio Windows; sin quitarla no se puede aplicar a mano.
@($p.SiPolicy.Rules.Rule | Where-Object { $_.Option -eq 'Enabled:Conditional Windows Lockdown Policy' }) | ForEach-Object { [void]$p.SiPolicy.Rules.RemoveChild($_) }
$p.Save($xml)
Set-RuleOption -FilePath $xml -Option 3   # auditoria
Set-RuleOption -FilePath $xml -Option 6   # politica sin firmar
$guid = (Set-CIPolicyIdInfo -FilePath $xml -PolicyName 'SkyDesk prueba SAC' -ResetPolicyID) -replace '.*(\{.*\}).*', '$1'
$cip = "$env:TEMP\$guid.cip"
[void](ConvertFrom-CIPolicy $xml $cip)
CiTool.exe --update-policy $cip -json | Out-Null
Start-Sleep 3

function Test-Exe($path, $label) {
  $t = Get-Date
  $proc = Start-Process $path -PassThru -ErrorAction SilentlyContinue
  Start-Sleep 8
  if ($proc) { taskkill /pid $proc.Id /T /F 2>$null | Out-Null }
  $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; Id = 3076, 3077; StartTime = $t } -ErrorAction SilentlyContinue)
  $files = @($ev | ForEach-Object { if ($_.Message -match '([^\\]+\.(exe|dll|node))\b') { $Matches[1] } } | Sort-Object -Unique)
  return [pscustomobject]@{ Label = $label; Blocked = $ev.Count; Files = $files }
}
# Control: un programa recien compilado y sin firma debe quedar rechazado; si no, la prueba no vale.
$probe = "$env:TEMP\sinfirma.exe"
Add-Type -TypeDefinition 'public class P { public static void Main() { System.Threading.Thread.Sleep(3000); } }' -OutputAssembly $probe -OutputType ConsoleApplication
$c = Test-Exe $probe 'control sin firma'
$a = Test-Exe (Join-Path $App 'SkyDesk.exe') 'SkyDesk'
$lines += "Control (programa sin firma): $(if ($c.Blocked) { 'rechazado, la prueba es valida' } else { 'NO rechazado, la prueba no es valida' })."
$lines += "SkyDesk bajo Smart App Control: $(if ($a.Blocked) { "SERIA BLOQUEADO ($($a.Files -join ', '))" } else { 'permitido' })."
$lines | Tee-Object $Report
if ($env:GITHUB_STEP_SUMMARY) { $lines | Add-Content $env:GITHUB_STEP_SUMMARY }
if (-not $c.Blocked -or $bad.Count) { exit 1 }
