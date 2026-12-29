; Inno Setup script, run by build-installer.ps1 once per architecture.
;
; Installs for the current user, without administrator rights, and registers
; the app for jjmaps:// links (docs/links.md).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef Arch
  #define Arch "x64"
#endif
#ifndef BuildDir
  #error BuildDir must point at the flutter build output (runner\Release)
#endif

#if Arch == "arm64"
  #define ArchAllowed "arm64"
#else
  ; Also installs on Windows on ARM, which runs x64 apps emulated.
  #define ArchAllowed "x64compatible"
#endif

; The same as MapLink.scheme in lib/links/map_link.dart.
#define Scheme "jjmaps"

[Setup]
; Updates find the installed version by this id, so it never changes.
AppId={{641EAB0F-C290-4191-878C-8779BA671FF9}
AppName=Maps
AppVersion={#AppVersion}
AppVerName=Maps {#AppVersion}
AppPublisher=johnnyjack123
AppPublisherURL=https://github.com/johnnyjack123/maps
AppSupportURL=https://github.com/johnnyjack123/maps/issues
AppUpdatesURL=https://github.com/johnnyjack123/maps/releases
VersionInfoVersion={#AppVersion}.0
DefaultDirName={autopf}\johnnyjack123 Maps
DisableProgramGroupPage=yes
DisableDirPage=auto
PrivilegesRequired=lowest
ArchitecturesAllowed={#ArchAllowed}
ArchitecturesInstallIn64BitMode={#ArchAllowed}
OutputBaseFilename=maps-{#AppVersion}-windows-{#Arch}-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\maps.exe
UninstallDisplayName=Maps
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
ChangesAssociations=yes
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "german"; MessagesFile: "compiler:Languages\German.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files of an earlier version that no longer exist must not linger.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Maps"; Filename: "{app}\maps.exe"
Name: "{autodesktop}\Maps"; Filename: "{app}\maps.exe"; Tasks: desktopicon

[Registry]
Root: HKA; Subkey: "Software\Classes\{#Scheme}"; ValueType: string; ValueName: ""; ValueData: "URL:Maps"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\{#Scheme}"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\{#Scheme}\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\maps.exe,0"
Root: HKA; Subkey: "Software\Classes\{#Scheme}\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\maps.exe"" ""%1"""

[Run]
Filename: "{app}\maps.exe"; Description: "{cm:LaunchProgram,Maps}"; Flags: nowait postinstall skipifsilent
