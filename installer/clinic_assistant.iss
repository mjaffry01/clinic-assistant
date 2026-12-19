; Makes ClinicAssistantSetup.exe. Run build_installer.ps1, which gathers the files first.
#define AppVersion "1.0.0"

[Setup]
AppId={{7E1B2C54-3B0F-4C7C-9C61-5D2E8A4F9D10}
AppName=Clinic Assistant
AppVersion={#AppVersion}
AppPublisher=Clinic Assistant
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\Clinic Assistant
DefaultGroupName=Clinic Assistant
DisableProgramGroupPage=yes
; For this Windows user only, so no administrator password is needed.
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputDir=output
OutputBaseFilename=ClinicAssistantSetup-{#AppVersion}
SetupIconFile=..\clinic_app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\clinic_app.exe
UninstallDisplayName=Clinic Assistant
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Tasks]
Name: desktop; Description: "Put Clinic Assistant on the desktop"
Name: serverstart; Description: "Open the Claude server by itself when Windows starts (needed for AI suggestions)"

[Files]
Source: "files\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\Clinic Assistant"; Filename: "{app}\clinic_app.exe"; WorkingDir: "{app}"
Name: "{group}\Claude server for Clinic Assistant"; Filename: "{app}\server\clinic_server.exe"; WorkingDir: "{app}\server"
Name: "{autodesktop}\Clinic Assistant"; Filename: "{app}\clinic_app.exe"; WorkingDir: "{app}"; Tasks: desktop
Name: "{userstartup}\Claude server for Clinic Assistant"; Filename: "{app}\server\clinic_server.exe"; WorkingDir: "{app}\server"; Flags: runminimized; Tasks: serverstart

[Run]
Filename: "{app}\server\clinic_server.exe"; Description: "Open the Claude server (asks for your Claude key the first time)"; WorkingDir: "{app}\server"; Flags: nowait postinstall skipifsilent
Filename: "{app}\clinic_app.exe"; Description: "Open Clinic Assistant"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

; Patient records and the Claude key are outside {app}. Removing or updating the app leaves them in place.
