; Makes ClinicAssistantSetup.exe. Run build_installer.ps1, which gathers the files first.
#ifndef AppVersion
  #define AppVersion "1.1.0"
#endif

; /DTestUrl=... makes a separate test setup: it treats Microsoft Visual C++ as missing, downloads from that address,
; and stops before running the file.
#ifdef TestUrl
  #define AppTitle "Clinic Assistant Test"
  #define VcUrl TestUrl
#else
  #define AppTitle "Clinic Assistant"
  #define VcUrl "https://aka.ms/vc14/vc_redist.x64.exe"
#endif

[Setup]
#ifdef TestUrl
AppId={{0C7D7A1E-52C1-4A0B-8E0B-7A1E52C14A0B}
#else
AppId={{7E1B2C54-3B0F-4C7C-9C61-5D2E8A4F9D10}
#endif
AppName={#AppTitle}
AppVersion={#AppVersion}
AppPublisher=Clinic Assistant
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\{#AppTitle}
DefaultGroupName={#AppTitle}
DisableProgramGroupPage=yes
; For this Windows user only, so no administrator password is needed.
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputDir=output
#ifdef TestUrl
OutputBaseFilename=TestSetup
#else
OutputBaseFilename=ClinicAssistantSetup-{#AppVersion}
#endif
SetupIconFile=..\clinic_app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\clinic_app.exe
UninstallDisplayName={#AppTitle}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
InfoBeforeFile=notice.txt

[Tasks]
Name: vcredist; Description: "Download Microsoft Visual C++ from Microsoft and install it (about 19 MB, Windows may ask for permission)"; Check: VcMissing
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
; After an update from inside the app: open everything again as it was.
Filename: "{app}\server\clinic_server.exe"; WorkingDir: "{app}\server"; Flags: nowait runminimized; Check: ReopenServer
Filename: "{app}\clinic_app.exe"; WorkingDir: "{app}"; Flags: nowait; Check: Updated
Filename: "{app}\server\clinic_server.exe"; Description: "Open the Claude server (asks for your Claude key the first time)"; WorkingDir: "{app}\server"; Flags: nowait postinstall skipifsilent; Check: not ReopenServer
Filename: "{app}\clinic_app.exe"; Description: "Open Clinic Assistant"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent
Filename: "ms-windows-store://pdp/?ProductId=9NKSQGP7F2NH"; Description: "Get WhatsApp from the Microsoft Store (to send prescriptions)"; Flags: shellexec nowait postinstall skipifsilent unchecked; Check: WhatsAppMissing

; Patient records and the Claude key are outside {app}. Removing or updating the app leaves them in place.

[Code]
var
  DownloadPage: TDownloadWizardPage;
  ServerWasOpen: Boolean;

{ The app carries its own copy of the Microsoft files, so it runs either way. The installed ones get Windows updates. }
function VcMissing: Boolean;
#ifndef TestUrl
var
  Installed, Major, Minor: Cardinal;
  Key: String;
#endif
begin
#ifdef TestUrl
  Result := True;
#else
  Key := 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64';
  Result := not (RegQueryDWordValue(HKLM64, Key, 'Installed', Installed) and (Installed = 1)
    and RegQueryDWordValue(HKLM64, Key, 'Major', Major) and RegQueryDWordValue(HKLM64, Key, 'Minor', Minor)
    and ((Major > 14) or ((Major = 14) and (Minor >= 40))));
#endif
end;

function WhatsAppMissing: Boolean;
begin
  Result := not RegKeyExists(HKCR, 'whatsapp');
end;

procedure InitializeWizard;
begin
  DownloadPage := CreateDownloadPage('Getting what this computer needs',
    'Downloading Microsoft Visual C++ from Microsoft. Press Stop to go on without it.', nil);
  DownloadPage.ShowBaseNameInsteadOfUrl := True;
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfo, MemoDir, MemoType, MemoComponents, MemoGroup, MemoTasks: String): String;
begin
  Result := 'This computer:' + NewLine + Space + 'Windows: suitable' + NewLine;
  if VcMissing then
    Result := Result + Space + 'Microsoft Visual C++: missing or old. The copy inside this setup is used if it is not downloaded' + NewLine
  else
    Result := Result + Space + 'Microsoft Visual C++: already here' + NewLine;
  if WhatsAppMissing then
    Result := Result + Space + 'WhatsApp: not found. You can get it at the end' + NewLine
  else
    Result := Result + Space + 'WhatsApp: already here' + NewLine;
  Result := Result + NewLine + MemoDir;
  if MemoTasks <> '' then
    Result := Result + NewLine + NewLine + MemoTasks;
end;

function Updated: Boolean;
begin
  Result := ExpandConstant('{param:UPDATED|0}') = '1';
end;

function ReopenServer: Boolean;
begin
  Result := ServerWasOpen;
end;

{ Runs a short command in 64-bit PowerShell: the 32-bit one cannot see where 64-bit programs are. [Text] goes in as a quoted word named $x. }
function PowerShell(Text, Command: String; var Code: Integer): Boolean;
begin
  StringChangeEx(Text, '''', '''''', True);
  Result := Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'),
    '-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$x = ''' + Text + '''; ' + Command + '"',
    '', SW_HIDE, ewWaitUntilTerminated, Code);
end;

{ Files cannot be replaced while they run. Waits for the app to close itself, and closes only the server in this folder. }
procedure CloseOurs;
var
  Code: Integer;
  Wait: String;
begin
  if Updated then
    Wait := 'Get-Process clinic_app -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq ($x + ''\clinic_app.exe'') } | Wait-Process -Timeout 20 -ErrorAction SilentlyContinue; ';
  ServerWasOpen := PowerShell(ExpandConstant('{app}'), Wait +
    '$s = Get-Process clinic_server -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq ($x + ''\server\clinic_server.exe'') }; ' +
    'if ($s) { $s | Stop-Process -Force; Start-Sleep 1; exit 7 } else { exit 0 }', Code) and (Code = 7);
  Log('RESULT: server was open: ' + IntToStr(Code));
end;

{ Runs only a file with a valid signature from Microsoft Corporation. }
function FromMicrosoft(FileName: String): Boolean;
var
  Code: Integer;
begin
  Result := PowerShell(FileName, '$s = Get-AuthenticodeSignature -LiteralPath $x; ' +
    'if ($s.Status -eq ''Valid'' -and $s.SignerCertificate.Subject -match ''(^|, )O=Microsoft Corporation(,|$)'') { exit 0 } else { exit 1 }',
    Code) and (Code = 0);
end;

{ Any failure here is told to the user and the setup goes on, because the app has its own copy. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Problem, FileName: String;
  Code: Integer;
begin
  Result := '';
  CloseOurs;
  if not WizardIsTaskSelected('vcredist') then exit;
  DownloadPage.Clear;
  DownloadPage.Add('{#VcUrl}', 'vc_redist.x64.exe', '');
  DownloadPage.Show;
  try
    try
      DownloadPage.Download;
      FileName := ExpandConstant('{tmp}\vc_redist.x64.exe');
      if not FromMicrosoft(FileName) then
        Problem := 'The downloaded file was not signed by Microsoft, so it was not opened.'
      else begin
#ifdef TestUrl
        Log('RESULT: signed by Microsoft, would run it now');
#else
        if not ShellExec('runas', FileName, '/install /passive /norestart', '', SW_SHOW, ewWaitUntilTerminated, Code) then
          Problem := 'Microsoft Visual C++ was not installed.'
        else if Code = 3010 then
          NeedsRestart := False { the app's own copy works until the next restart }
        else if (Code <> 0) and (Code <> 1638) then
          Problem := 'Microsoft Visual C++ was not installed (code ' + IntToStr(Code) + ').';
#endif
      end;
    except
      if DownloadPage.AbortedByUser then
        Problem := 'The download was stopped.'
      else
        Problem := 'The download did not work. ' + GetExceptionMessage;
    end;
  finally
    DownloadPage.Hide;
  end;
  if Problem <> '' then begin
    Log('RESULT: ' + Problem);
    SuppressibleMsgBox(Problem + #13#10#13#10 + 'Clinic Assistant will use its own copy of these files, so you can carry on.',
      mbInformation, MB_OK, IDOK);
  end;
end;
