# Run from app/ after flutter build windows --release.
$ErrorActionPreference = 'Stop'
$folder = 'build/windows/x64/runner/Release'
if (!(Test-Path "$folder/dartcad.exe")) { throw 'Missing Windows build' }
$kit = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\makeappx.exe" |
  Sort-Object FullName -Descending | Select-Object -First 1
if (!$kit) { throw 'Install the Windows 10 or 11 SDK' }
$version = ((Select-String '^version: (\d+\.\d+\.\d+)' pubspec.yaml).Matches[0].Groups[1].Value)
if (!$version) { throw 'Missing app version' }
[xml]$manifest = Get-Content -Raw "$PSScriptRoot/AppxManifest.xml"
$manifest.Package.Identity.Version = "$version.0"
$manifest.Save("$PWD/$folder/AppxManifest.xml")
New-Item -ItemType Directory -Force "$folder/Assets" | Out-Null
Add-Type -AssemblyName System.Drawing
$source = [System.Drawing.Image]::FromFile("$PWD/web/icons/Icon-512.png")
try {
  foreach ($size in 44,50,150) {
    $name = if ($size -eq 50) { 'StoreLogo' } else { "Square$size" }
    $icon = [System.Drawing.Bitmap]::new($source, $size, $size)
    try { $icon.Save("$PWD/$folder/Assets/$name.png", [System.Drawing.Imaging.ImageFormat]::Png) }
    finally { $icon.Dispose() }
  }
} finally { $source.Dispose() }
# Ship the matching VC runtime with the full-trust desktop executable.
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products '*' -property installationPath
$crt = Get-ChildItem "$vs/VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT" -Directory |
  Sort-Object FullName -Descending | Select-Object -First 1
if (!$crt) { throw 'Missing Visual C++ runtime' }
Copy-Item "$($crt.FullName)/*.dll" -Destination $folder -Force
& $kit.FullName pack /d $folder /p "build/DartCAD-$version-x64.msix" /o
if ($LASTEXITCODE -ne 0) { throw 'MSIX validation failed' }
