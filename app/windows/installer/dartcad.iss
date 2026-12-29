; The Windows installer of DartCAD, built with Inno Setup 6 or later by
; .github/workflows/windows.yml:
;
;   iscc /DVersion=0.1.0 /DSource=<folder of dartcad.exe> /DOutput=<folder> dartcad.iss
;
; It installs for one person by default, which needs no administrator.

#ifndef Version
  #error Give the version with /DVersion=
#endif
#ifndef Source
  #error Give the folder of dartcad.exe with /DSource=
#endif
#ifndef Output
  #define Output "."
#endif

[Setup]
; Never change this: it is how a newer version finds the older one.
AppId={{B9C1F7A4-3E0D-4C55-9A86-2D7E51F0C3AD}
AppName=DartCAD
AppVersion={#Version}
AppVerName=DartCAD {#Version}
AppPublisher=Railway Engineering Solutions Pty Ltd
VersionInfoVersion={#Version}
DefaultDirName={autopf}\DartCAD
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog commandline
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
ChangesAssociations=yes
; DartCAD must be closed first, so that no unsaved drawing is lost. The name
; is the one in app/windows/runner/opened_files.cpp.
AppMutex=Local\DartCAD.Running
CloseApplications=no
OutputDir={#Output}
OutputBaseFilename=DartCAD-{#Version}-windows-x64-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\dartcad.exe
UninstallDisplayName=DartCAD
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes

[Tasks]
Name: desktopicon; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files of an older version that this one no longer has.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\..\..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\..\..\NOTICE"; DestDir: "{app}"; DestName: "NOTICE.txt"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\DartCAD"; Filename: "{app}\dartcad.exe"
Name: "{autodesktop}\DartCAD"; Filename: "{app}\dartcad.exe"; Tasks: desktopicon

[Registry]
; DartCAD is offered under "Open with" and in Settings > Default apps. Windows
; lets only the person choose the default, so nothing is taken over here.
Root: HKA; Subkey: "Software\Classes\DartCAD.Drawing"; ValueType: string; ValueData: "CAD drawing"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\DartCAD.Drawing\DefaultIcon"; ValueType: string; ValueData: "{app}\dartcad.exe,0"
Root: HKA; Subkey: "Software\Classes\DartCAD.Drawing\shell\open\command"; ValueType: string; ValueData: """{app}\dartcad.exe"" ""%1"""
Root: HKA; Subkey: "Software\Classes\.dwg\OpenWithProgids"; ValueType: string; ValueName: "DartCAD.Drawing"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.dxf\OpenWithProgids"; ValueType: string; ValueName: "DartCAD.Drawing"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\.dgn\OpenWithProgids"; ValueType: string; ValueName: "DartCAD.Drawing"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe"; ValueType: string; ValueName: "FriendlyAppName"; ValueData: "DartCAD"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\shell\open\command"; ValueType: string; ValueData: """{app}\dartcad.exe"" ""%1"""
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\SupportedTypes"; ValueType: string; ValueName: ".dwg"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\SupportedTypes"; ValueType: string; ValueName: ".dxf"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\SupportedTypes"; ValueType: string; ValueName: ".dgn"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\SupportedTypes"; ValueType: string; ValueName: ".step"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\SupportedTypes"; ValueType: string; ValueName: ".stp"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Applications\dartcad.exe\SupportedTypes"; ValueType: string; ValueName: ".pdf"; ValueData: ""
Root: HKA; Subkey: "Software\DartCAD\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "DartCAD"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\DartCAD\Capabilities"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "View and edit DWG, DXF and DGN drawings"
Root: HKA; Subkey: "Software\DartCAD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dwg"; ValueData: "DartCAD.Drawing"
Root: HKA; Subkey: "Software\DartCAD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dxf"; ValueData: "DartCAD.Drawing"
Root: HKA; Subkey: "Software\DartCAD\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dgn"; ValueData: "DartCAD.Drawing"
Root: HKA; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "DartCAD"; ValueData: "Software\DartCAD\Capabilities"; Flags: uninsdeletevalue

[Run]
Filename: "{app}\dartcad.exe"; Description: "{cm:LaunchProgram,DartCAD}"; Flags: nowait postinstall skipifsilent
