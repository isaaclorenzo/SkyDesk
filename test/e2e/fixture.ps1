# Test window. Writes its state to the file given in -State every time something changes. ASCII only.
param([string]$State)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$f = New-Object System.Windows.Forms.Form
$f.Text = 'SkyDesk Fixture'; $f.StartPosition = 'Manual'; $f.Location = '80,60'; $f.ClientSize = '520,420'
$s = @{ name = ''; notes = ''; password = 'hunter2'; saved = 0; sent = 0; check = $false; double = 0; context = 0; tail = 0 }
function Save { [IO.File]::WriteAllText("$State.tmp", ($s | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding $false)); Move-Item -Force "$State.tmp" $State }
function Add($type, $name, $x, $y, $w, $h, $text) { $c = New-Object "System.Windows.Forms.$type"; if ($name) { $c.AccessibleName = $name }; $c.SetBounds($x, $y, $w, $h); if ($text) { $c.Text = $text }; $f.Controls.Add($c); return $c }
$name = Add 'TextBox' 'Nombre' 20 20 220 24
$name.Add_TextChanged({ $s.name = $name.Text; Save })
$notes = Add 'TextBox' 'Notas' 20 60 0 0
$notes.Multiline = $true; $notes.AcceptsReturn = $true; $notes.SetBounds(20, 60, 220, 80)
$notes.Add_TextChanged({ $s.notes = $notes.Text; Save })
$pass = Add 'TextBox' 'Clave' 20 160 220 24
$pass.UseSystemPasswordChar = $true
$pass.Text = 'hunter2'
$pass.Add_TextChanged({ $s.password = $pass.Text; Save })
$save = Add 'Button' 'Guardar' 280 20 120 30 'Guardar'
$save.Add_Click({ $s.saved++; Save })
$send = Add 'Button' 'Enviar' 280 60 120 30 'Enviar'
$send.Add_Click({ $s.sent++; Save })
$chk = Add 'CheckBox' 'Activar' 280 100 160 24 'Activar'
$chk.Add_CheckedChanged({ $s.check = $chk.Checked; Save })
$pad = Add 'Label' 'Zona' 280 140 160 50 'Zona'
$pad.BackColor = 'LightSteelBlue'
$pad.Add_MouseDoubleClick({ $s.double++; Save })
$pad.Add_MouseClick({ if ($_.Button -eq 'Right') { $s.context++; Save } })
$list = Add 'ListBox' 'Lista' 20 210 220 180
1..60 | ForEach-Object { [void]$list.Items.Add("Elemento $_") }
$list.Add_SelectedIndexChanged({ $s.tail = $list.SelectedIndex + 1; Save })
$modal = Add 'Button' 'Aviso' 280 210 120 30 'Aviso'
$modal.Add_Click({ [void][System.Windows.Forms.MessageBox]::Show('Hola', 'Aviso modal') })
$st = Add 'Label' '' 280 290 200 20 'En espera'
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1200
$timer.Add_Tick({ $timer.Stop(); $st.Text = 'Descarga terminada' })
$load = Add 'Button' 'Cargar' 280 250 120 30 'Cargar'
$load.Add_Click({ $timer.Start() })
$f.Add_Shown({ $f.Activate(); Save })
[void]$f.ShowDialog()
