# Installs DartCAD from -Setup, opens drawings in it as double-clicking them
# would, and removes it again. Pictures of the screen go to -Pictures.
#
# For a machine without DartCAD on it, such as GitHub's: it removes it.
param(
  [Parameter(Mandatory)][string]$Setup,
  [Parameter(Mandatory)][string]$Pictures
)
$ErrorActionPreference = 'Stop'
$company = 'Railway Engineering Solutions Pty Ltd'

function Check($ok, $what) {
  if (!$ok) { throw "Failed: $what" }
  Write-Host "ok: $what"
}

function Picture($name) {
  Add-Type -AssemblyName System.Windows.Forms, System.Drawing
  $screen = [Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bitmap = [Drawing.Bitmap]::new($screen.Width, $screen.Height)
  $graphics = [Drawing.Graphics]::FromImage($bitmap)
  $graphics.CopyFromScreen($screen.Location, [Drawing.Point]::Empty, $screen.Size)
  $bitmap.Save((Join-Path $Pictures "$name.png"))
  $graphics.Dispose()
  $bitmap.Dispose()
}

function Running { @(Get-Process dartcad -ErrorAction SilentlyContinue) }

# WaitForExit also succeeds when the process crashes. Preserve the note
# before restarting, since the next launch can consume it.
# Keep the launch handle. A process rediscovered by name can lose its
# exit code once it has terminated.
function Close-DartCAD($process, $stage) {
  Check ($process.CloseMainWindow()) "close requested after $stage"
  Check ($process.WaitForExit(20000)) "closed after $stage"
  $note = "$env:APPDATA\$company\DartCAD\crash-note.txt"
  $crashed = Test-Path -LiteralPath $note
  if ($crashed) {
    Copy-Item -LiteralPath $note -Destination "$Pictures\$stage-crash-note.txt"
  }
  Check ($process.ExitCode -eq 0) "exit after $stage (code $($process.ExitCode))"
  Check (!$crashed) "no crash note after $stage"
}

# Until the app remembers $file as open. It writes that down as it opens it.
function WaitOpen($file) {
  $settings = "$env:APPDATA\$company\DartCAD\shared_preferences.json"
  for ($i = 0; $i -lt 60; $i++) {
    if ((Test-Path $settings) -and (Get-Content $settings -Raw).Contains($file)) { return $true }
    Start-Sleep 1
  }
  if (Test-Path $settings) { Get-Content $settings -Raw | Write-Host }
  Get-ChildItem $env:APPDATA -Recurse -Filter shared_preferences.json | Write-Host
  return $false
}

$Pictures = (New-Item -ItemType Directory -Force $Pictures).FullName
$work = (New-Item -ItemType Directory -Force "$env:RUNNER_TEMP\try dartcad").FullName

function Drawing($name, $lines) {
  $text = "0`nSECTION`n2`nENTITIES`n"
  foreach ($l in $lines) {
    $text += "0`nLINE`n8`n0`n10`n$($l[0])`n20`n$($l[1])`n11`n$($l[2])`n21`n$($l[3])`n"
  }
  $text += "0`nTEXT`n8`n0`n10`n10`n20`n40`n40`n8`n1`n$name`n0`nENDSEC`n0`nEOF`n"
  Set-Content -Path "$work\$name" -Value $text
  "$work\$name"
}
$one = Drawing 'first plan.dxf' @((0, 0, 100, 0), (100, 0, 100, 80), (100, 80, 0, 80), (0, 80, 0, 0))
$two = Drawing 'second plan.dxf' @((0, 0, 100, 0), (100, 0, 50, 80), (50, 80, 0, 0))
$pdf = "$work\third plan.pdf"
Push-Location packages/cad_pdf
dart run tool/export_pdf.dart $one $pdf "$env:windir\Fonts\arial.ttf"
Pop-Location
Check (Test-Path $pdf) 'a PDF to open'
$part = "$work\fourth part.step"
Push-Location packages/cad_solid
dart run tool/write_step.dart $part
Pop-Location
Check (Test-Path $part) 'a 3D part to open'

$install = Start-Process $Setup '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CURRENTUSER', "/LOG=$Pictures\install.txt" -Wait -PassThru
Check ($install.ExitCode -eq 0) "the installer ends well ($($install.ExitCode))"
$app = "$env:LOCALAPPDATA\Programs\DartCAD\dartcad.exe"
Check (Test-Path $app) 'the app is there'
Check ((Get-Item $app).VersionInfo.CompanyName -eq $company) 'the app has the correct company name'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{B9C1F7A4-3E0D-4C55-9A86-2D7E51F0C3AD}_is1'
Check ((Get-ItemProperty $uninstallKey).Publisher -eq $company) 'Windows lists the correct publisher'
Check (Test-Path "$env:LOCALAPPDATA\Programs\DartCAD\vcruntime140.dll") 'its runtime is there'
Check (Test-Path 'HKCU:\Software\Classes\DartCAD.Drawing\shell\open\command') 'it is offered for drawings'
$command = (Get-Item 'HKCU:\Software\Classes\DartCAD.Drawing\shell\open\command').GetValue('')
Check ($command -eq "`"$app`" `"%1`"") "the command is right: $command"

$instance = Start-Process $app "`"$one`"" -PassThru
Check (WaitOpen 'first plan.dxf') 'a drawing opens as the app starts'
Start-Sleep 8
Picture '1-first'
Check ((Running).Count -eq 1) 'one is running'

Close-DartCAD $instance 'drawing'
$instance = Start-Process $app "`"$one`"" -PassThru
Start-Sleep 8
Check ((Running).Count -eq 1) 'the drawing opens again'

Start-Process $app "`"$two`""
Check (WaitOpen 'second plan.dxf') 'a second drawing goes to the running app'
Start-Sleep 5
Picture '2-second'
Check ((Running).Count -eq 1) 'still one is running'

Start-Process $app "`"$pdf`""
Check (WaitOpen 'third plan.pdf') 'a PDF goes there too'
Start-Sleep 8
Picture '3-pdf'
Check ((Running).Count -eq 1) 'it is still running'

Start-Process $app "`"$part`""
Check (WaitOpen 'fourth part.step') 'a 3D part goes there too'
Start-Sleep 8
Picture '4-part'
Check ((Running).Count -eq 1) 'it still runs with a 3D view'

# Nothing was changed, so it closes without asking.
Close-DartCAD $instance 'part'

$instance = Start-Process $app -PassThru
Start-Sleep 10
Picture '5-again'
Check ((Running).Count -eq 1) 'it starts again with the same files'
Close-DartCAD $instance 'restart'

$remove = Start-Process "$env:LOCALAPPDATA\Programs\DartCAD\unins000.exe" '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait -PassThru
Check ($remove.ExitCode -eq 0) 'it can be removed'
for ($i = 0; $i -lt 20 -and (Test-Path $app); $i++) { Start-Sleep 1 }
Check (!(Test-Path $app)) 'the app is gone'
Check (!(Test-Path $uninstallKey)) 'the uninstall entry is gone'
Check (!(Test-Path 'HKCU:\Software\Classes\DartCAD.Drawing')) 'and is offered no more'
