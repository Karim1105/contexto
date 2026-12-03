; Inno Setup 6 script — run after `flutter build windows --release`.
; Produces Output\Contexto-Setup.exe. Models are downloaded in-app on first run
; (or bundle them: uncomment the [Files] model lines and the app will find them).
#define AppName "Contexto"
#define AppVersion "1.0.0"
#define Build "..\build\windows\x64\runner\Release"

[Setup]
AppId={{6B0F2E3C-6A57-4C64-9D0E-5B7E7B1A2C11}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Graduation Project
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
OutputBaseFilename=Contexto-Setup
Compression=lzma2/ultra64
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
DiskSpanning=no

[Files]
Source: "{#Build}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
; Optional fully-offline installer (adds ~7 GB):
; Source: "..\..\models\Hy-MT3-1.8B-Q8_0.gguf"; DestDir: "{userappdata}\com.gradproject\contexto\models"
; Source: "..\..\models\Hy-MT3-7B-Q4_K_M.gguf"; DestDir: "{userappdata}\com.gradproject\contexto\models"

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\contexto.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\contexto.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Run]
Filename: "{app}\contexto.exe"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent
