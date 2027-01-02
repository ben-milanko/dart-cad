$ErrorActionPreference = 'Stop'
Set-Location app
flutter build windows --release
if ($LASTEXITCODE) { throw 'Flutter failed' }
./packaging/windows/pack.ps1
New-Item -ItemType Directory -Force build/store | Out-Null
Move-Item "build/DartCAD-$env:VERSION-x64.msix" build/store/DartCAD.msix
