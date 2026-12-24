# UI Automation host. Reads one JSON request per line on stdin, writes one JSON reply per line on stdout.
# Uses only the UI Automation assemblies that ship with Windows. ASCII only: PowerShell 5.1 reads this file as ANSI.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, WindowsBase, System.Web.Extensions
$utf8 = New-Object System.Text.UTF8Encoding $false
$in = New-Object System.IO.StreamReader ([Console]::OpenStandardInput()), $utf8
$out = New-Object System.IO.StreamWriter ([Console]::OpenStandardOutput()), $utf8
$out.AutoFlush = $true
$json = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$json.MaxJsonLength = 50000000

$AE = [System.Windows.Automation.AutomationElement]
$pInvoke = $AE::IsInvokePatternAvailableProperty
$pValue = $AE::IsValuePatternAvailableProperty
$pToggle = $AE::IsTogglePatternAvailableProperty
$pExpand = $AE::IsExpandCollapsePatternAvailableProperty
$pSelect = $AE::IsSelectionItemPatternAvailableProperty
$pScroll = $AE::IsScrollPatternAvailableProperty
$vValue = [System.Windows.Automation.ValuePattern]::ValueProperty
$vReadOnly = [System.Windows.Automation.ValuePattern]::IsReadOnlyProperty
$vToggle = [System.Windows.Automation.TogglePattern]::ToggleStateProperty
$vExpand = [System.Windows.Automation.ExpandCollapsePattern]::ExpandCollapseStateProperty
$vSelected = [System.Windows.Automation.SelectionItemPattern]::IsSelectedProperty

$cr = New-Object System.Windows.Automation.CacheRequest
$cr.TreeFilter = [System.Windows.Automation.Automation]::ControlViewCondition
foreach ($p in @($AE::RuntimeIdProperty, $AE::NameProperty, $AE::ControlTypeProperty, $AE::BoundingRectangleProperty,
    $AE::IsPasswordProperty, $AE::IsEnabledProperty, $AE::HasKeyboardFocusProperty, $AE::HelpTextProperty,
    $pInvoke, $pValue, $pToggle, $pExpand, $pSelect, $pScroll, $vValue, $vReadOnly, $vToggle, $vExpand, $vSelected)) { $cr.Add($p) }
$visible = New-Object System.Windows.Automation.PropertyCondition ($AE::IsOffscreenProperty, $false)

$byId = @{}
$byRuntime = @{}
$next = 1

function Get-ShortType($el) { return $el.Cached.ControlType.ProgrammaticName.Substring(12) }

function Read-Tree($req) {
  $rows = [System.Collections.ArrayList]::new()
  $seen = @{}
  $truncated = $false
  $failure = $null
  foreach ($hwnd in $req.hwnds) {
    $scope = $cr.Activate()
    try {
      $root = $AE::FromHandle([IntPtr][long]$hwnd)
      $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $visible)
    } catch { $failure = $_; continue } finally { $scope.Dispose() }
    foreach ($el in $all) {
      if ($rows.Count -ge $req.max) { $truncated = $true; break }
      $c = $el.Cached
      $type = $c.ControlType.ProgrammaticName.Substring(12)
      if ($type -eq 'Thumb' -or $type -eq 'Separator' -or $type -eq 'ScrollBar' -or $type -eq 'TitleBar') { continue }
      $r = $c.BoundingRectangle
      if ($r.IsEmpty -or $r.Width -lt 2 -or $r.Height -lt 2) { continue }
      $flags = 0
      if ($c.IsEnabled) { $flags = $flags -bor 1 }
      if ($c.IsPassword) { $flags = $flags -bor 2 }
      if ($el.GetCachedPropertyValue($pInvoke)) { $flags = $flags -bor 4 }
      $value = ''
      if ($el.GetCachedPropertyValue($pValue)) {
        $flags = $flags -bor 8
        if ($el.GetCachedPropertyValue($vReadOnly)) { $flags = $flags -bor 1024 }
        if (-not $c.IsPassword) { $value = [string]$el.GetCachedPropertyValue($vValue) }
      }
      $state = ''
      if ($el.GetCachedPropertyValue($pToggle)) { $flags = $flags -bor 16; $state = [string]$el.GetCachedPropertyValue($vToggle) }
      if ($el.GetCachedPropertyValue($pExpand)) { $flags = $flags -bor 32; $state = [string]$el.GetCachedPropertyValue($vExpand) }
      if ($el.GetCachedPropertyValue($pSelect)) { $flags = $flags -bor 64; if ($el.GetCachedPropertyValue($vSelected)) { $state = 'Selected' } }
      if ($el.GetCachedPropertyValue($pScroll)) { $flags = $flags -bor 128 }
      if ($c.HasKeyboardFocus) { $flags = $flags -bor 512 }
      $name = $c.Name
      if (-not $name) { $name = $c.HelpText }
      if (-not $name -and -not $value -and (($flags -band 0x9C) -eq 0)) { continue }
      if ($name -and $name.Length -gt 300) { $name = $name.Substring(0, 300) }
      if ($value.Length -gt 300) { $value = $value.Substring(0, 300) }
      $rid = [string]::Join('.', $el.GetCachedPropertyValue($AE::RuntimeIdProperty))
      $id = $script:byRuntime[$rid]
      if (-not $id) { $id = $script:next; $script:next++ }
      $seen[$rid] = $id
      $script:byId[[int]$id] = $el
      [void]$rows.Add(@([int]$id, $type, $name, $value, [int]$r.X, [int]$r.Y, [int]$r.Width, [int]$r.Height, $flags, $state))
    }
  }
  if ($failure -and $rows.Count -eq 0) { throw $failure }
  # Forget elements that are no longer on screen so a stale id fails instead of hitting something else.
  $keep = @{}
  foreach ($id in $seen.Values) { $keep[[int]$id] = $script:byId[[int]$id] }
  $script:byId = $keep
  $script:byRuntime = $seen
  return @{ rows = $rows; truncated = $truncated }
}

function Get-Pattern($el, $pattern) {
  $p = $null
  if ($el.TryGetCurrentPattern($pattern, [ref]$p)) { return $p }
  return $null
}

function Invoke-Action($req) {
  $el = $byId[[int]$req.id]
  if (-not $el) { throw 'stale' }
  switch ($req.action) {
    'rect' {
      try { $c = $el.Current } catch { throw 'stale' }
      $r = $c.BoundingRectangle
      if ($r.IsEmpty) { throw 'stale' }
      return @{ x = $r.X; y = $r.Y; w = $r.Width; h = $r.Height; name = $c.Name; type = $c.ControlType.ProgrammaticName.Substring(12); enabled = $c.IsEnabled; password = $c.IsPassword; offscreen = $c.IsOffscreen }
    }
    'show' { $p = Get-Pattern $el ([System.Windows.Automation.ScrollItemPattern]::Pattern); if ($p) { $p.ScrollIntoView(); return @{ done = $true } }; return @{ done = $false } }
    'focus' { $el.SetFocus(); return @{ done = $true } }
    'value' {
      $p = Get-Pattern $el ([System.Windows.Automation.ValuePattern]::Pattern)
      if (-not $p -or $p.Current.IsReadOnly) { return @{ done = $false } }
      $p.SetValue([string]$req.text)
      return @{ done = $true; value = [string]$p.Current.Value }
    }
    'press' {
      $p = Get-Pattern $el ([System.Windows.Automation.InvokePattern]::Pattern); if ($p) { $p.Invoke(); return @{ done = $true } }
      $p = Get-Pattern $el ([System.Windows.Automation.TogglePattern]::Pattern); if ($p) { $p.Toggle(); return @{ done = $true } }
      $p = Get-Pattern $el ([System.Windows.Automation.SelectionItemPattern]::Pattern); if ($p) { $p.Select(); return @{ done = $true } }
      $p = Get-Pattern $el ([System.Windows.Automation.ExpandCollapsePattern]::Pattern)
      if ($p) { if ([string]$p.Current.ExpandCollapseState -eq 'Collapsed') { $p.Expand() } else { $p.Collapse() }; return @{ done = $true } }
      return @{ done = $false }
    }
  }
  throw 'unknown action'
}

function Get-Info($el, $rect) {
  # Names of the element and its closest ancestors: the click target may be an icon inside a button.
  $names = [System.Collections.ArrayList]::new()
  $walker = [System.Windows.Automation.TreeWalker]::ControlViewWalker
  $first = $el.Current
  $n = $el
  for ($i = 0; $i -lt 3 -and $n; $i++) {
    $c = $n.Current
    $t = $c.ControlType.ProgrammaticName.Substring(12)
    if ($i -gt 0 -and $t -notin 'Button', 'Hyperlink', 'MenuItem', 'ListItem', 'SplitButton', 'TabItem', 'CheckBox') { break }
    if ($c.Name) { [void]$names.Add($c.Name) } elseif ($c.HelpText) { [void]$names.Add($c.HelpText) }
    $n = $walker.GetParent($n)
  }
  return @{ name = $first.Name; names = $names; type = $first.ControlType.ProgrammaticName.Substring(12); password = $first.IsPassword }
}

$out.WriteLine('{"ready":true}')
while ($null -ne ($line = $in.ReadLine())) {
  if (-not $line) { continue }
  $id = $null
  try {
    $req = $json.DeserializeObject($line)
    $id = $req.rid
    switch ($req.cmd) {
      'tree' { $res = Read-Tree $req }
      'act' { $res = Invoke-Action $req }
      'at' { $res = Get-Info ($AE::FromPoint((New-Object System.Windows.Point ([double]$req.x), ([double]$req.y)))) }
      'focused' { $res = Get-Info ($AE::FocusedElement) }
      default { throw 'unknown command' }
    }
    # Function and New-Object output arrives wrapped in PSObject, which the serializer cannot walk.
    $out.WriteLine($json.Serialize(@{ rid = $id; ok = $true; res = $res.PSObject.BaseObject }))
  } catch {
    $e = $_.Exception
    while ($e.InnerException) { $e = $e.InnerException }
    $out.WriteLine($json.Serialize(@{ rid = $id; ok = $false; error = $e.Message }))
  }
}
