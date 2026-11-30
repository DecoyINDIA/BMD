; BMD's Windows installer (Inno Setup 6). Built by tools/installer/build.ps1,
; which passes /DAppVersion=..., /DArch=... and /DBin=... and, when a certificate is set up,
; /DSign with /Sbmdsign=...
;
; Install for the current user (no administrator rights, %LOCALAPPDATA%\Programs) or for
; everyone (Program Files); the wizard asks. Tasks: browser integration (native messaging host
; for Chrome, Edge, Brave and Firefox), .torrent files and magnet links, start with Windows, a
; desktop shortcut. A running BMD is asked to save and quit first (/exit). Uninstalling asks
; whether to keep the download list and settings; removing them also removes BMD's sign-ins from
; Windows Credential Manager (bmd --forget-sign-ins).

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#define AppName "BMD"
#define AppExe "bmd.exe"
#define HostExe "bmd-nmhost.exe"
#define Root "..\.."
; The processor (build.ps1 -Arch): x64, arm64 or x86, an installer each; and the folder its
; programs were built in (target\<Rust's target>\release).
#ifndef Arch
  #define Arch "x64"
#endif
#ifndef Bin
  #define Bin Root + "\target\x86_64-pc-windows-msvc\release"
#endif

[Setup]
; Never change AppId: upgrades and the uninstaller find the installation by it.
AppId={{1F73B768-2362-49F4-9ADD-89F142B3DEF1}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=DecoyINDIA
#define ProductURL "https://xolver.in/products/bmd/"
AppPublisherURL={#ProductURL}
AppSupportURL=https://xolver.in/products/bmd/#help
AppUpdatesURL=https://github.com/DecoyINDIA/BMD/releases
AppCopyright=Copyright (C) 2026 DecoyINDIA
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
; The Run entry is the installing user's, also when installing for everyone.
UsedUserAreasWarning=no
; One installer per processor, all with the same AppId: the ARM64 one run on a Windows on ARM PC
; that has the x64 one replaces it in place. x64 runs on x64 Windows and, emulated, on Windows 11
; on ARM; ARM64 on Windows on ARM only; the 32-bit one on 32-bit Windows only (x86os): on a 64-bit
; one it would replace a per-user x64 copy (which would then update to the 32-bit files for good)
; or add a second copy in Program Files (x86). There Setup refuses with its own message, which
; names the processors it is for.
#if Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#elif Arch == "x86"
ArchitecturesAllowed=x86os
#else
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif
MinVersion=10.0
WizardStyle=modern
SetupIconFile={#Root}\crates\app\assets\icons\app\bmd.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
OutputDir={#Root}\target\dist
; x64's keeps the name it had before there were others: BMD's Update now looks for it by name.
#if Arch == "x64"
OutputBaseFilename=BMD-{#AppVersion}-setup
#else
OutputBaseFilename=BMD-{#AppVersion}-setup-{#Arch}
#endif
; A 64 MB dictionary (#25): an 8 MB one (lzma2/max) only finds what repeats close by in the
; solid archive. A few MB smaller; building needs about 750 MB of memory, installing 64 MB.
Compression=lzma2/ultra64
SolidCompression=yes
ChangesAssociations=yes
; A running BMD is asked to quit by [Code] (it holds the mutex BlackMarlinDownloader.Running);
; AppMutex isn't used because it would refuse to start before that. Restart Manager is the
; fallback for anything else holding the files (a browser running the host).
CloseApplications=yes
VersionInfoVersion={#AppVersion}
VersionInfoCompany=DecoyINDIA
VersionInfoDescription={#AppName} setup
VersionInfoProductName={#AppName}
#ifdef Sign
SignTool=bmdsign
SignedUninstaller=yes
  #define SignFlag "signonce"
#else
  #define SignFlag ""
#endif

; Every interface language (i18n/languages.tsv): tools/installer/languages.py writes the list and
; the translations of the messages below. The wizard starts in Windows' display language.
#include "languages.iss"

[CustomMessages]
lang_en.TaskBrowser=Set up &browser integration (Chrome, Edge, Brave, Firefox)
lang_en.TaskTorrents=Open .&torrent files and magnet links with {#AppName}
lang_en.TaskStartup=Start {#AppName} when &Windows starts
lang_en.TaskGroupOther=Other:
lang_en.Launch=Start {#AppName}
lang_en.KeepData=Also delete your download list and settings?%n%nYour downloaded files are not touched either way.

; 32-bit Windows' setup run on 64-bit Windows (x86os above): which setup to take instead. Other
; languages show Setup's own message, that this Windows isn't supported.
#if Arch == "x86"
[Messages]
lang_en.WindowsVersionNotSupported=This is the setup for 32-bit Windows, and this computer runs 64-bit Windows. Download BMD-{#AppVersion}-setup.exe instead (or BMD-{#AppVersion}-setup-arm64.exe on a Windows on ARM PC).
#endif

[Tasks]
Name: "browser"; Description: "{cm:TaskBrowser}"
Name: "torrents"; Description: "{cm:TaskTorrents}"
Name: "startup"; Description: "{cm:TaskStartup}"
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:TaskGroupOther}"; Flags: unchecked

[Files]
Source: "{#Bin}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion {#SignFlag}
Source: "{#Bin}\{#HostExe}"; DestDir: "{app}"; Flags: ignoreversion {#SignFlag}
Source: "{#Bin}\bmd-cli.exe"; DestDir: "{app}"; Flags: ignoreversion {#SignFlag}
Source: "{#Bin}\bmd-mcp.exe"; DestDir: "{app}"; Flags: ignoreversion {#SignFlag}
; The extension, for "Load unpacked" (Chromium) and about:debugging (Firefox) until it is in
; the stores.
Source: "{#Root}\target\extension\chromium\*"; DestDir: "{app}\extension\chromium"; Flags: ignoreversion recursesubdirs
Source: "{#Root}\target\extension\bmd-firefox.xpi"; DestDir: "{app}\extension"; Flags: ignoreversion
Source: "{#Root}\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "{#Root}\ATTRIBUTION.md"; DestDir: "{app}"; DestName: "ATTRIBUTION.txt"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
; The language chosen in the wizard ({language}: "lang_" + a languages.tsv code with "_" for "-",
; see languages.py inno_name). The app
; takes it on its first start, when it has no language setting yet (settings.rs), then deletes it.
Root: HKCU; Subkey: "Software\BlackMarlinDownloader"; ValueType: string; ValueName: "InstallLanguage"; ValueData: "{language}"; Flags: uninsdeletevalue uninsdeletekeyifempty
; Start with Windows: the same value Options -> "Launch on startup" writes and reads, with the
; argument that starts BMD in the notification area (#226; win32.rs startup_command).
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "BlackMarlinDownloader"; ValueData: """{app}\{#AppExe}"" /startup"; Flags: uninsdeletevalue; Tasks: startup
; The "torrents" task, ticked or not: Torrent settings' switch on the app's first start that hasn't
; decided it (#1058: it then also decides whether the browser hands .torrent downloads over;
; settings.rs settle_torrent_handler). Only read, once.
Root: HKCU; Subkey: "Software\BlackMarlinDownloader"; ValueType: string; ValueName: "InstallTorrents"; ValueData: "1"; Flags: uninsdeletevalue uninsdeletekeyifempty; Tasks: torrents
Root: HKCU; Subkey: "Software\BlackMarlinDownloader"; ValueType: string; ValueName: "InstallTorrents"; ValueData: "0"; Flags: uninsdeletevalue uninsdeletekeyifempty; Tasks: not torrents
; .torrent files and magnet links (HKA: the user's or everyone's classes, as installed).
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.torrent"; ValueType: string; ValueName: ""; ValueData: "Torrent file"; Flags: uninsdeletekey; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.torrent\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{#AppExe},0"; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.torrent\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"" ""%1"""; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\.torrent"; ValueType: string; ValueName: ""; ValueData: "BlackMarlinDownloader.torrent"; Flags: uninsdeletekeyifempty; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\.torrent\OpenWithProgids"; ValueType: string; ValueName: "BlackMarlinDownloader.torrent"; ValueData: ""; Flags: uninsdeletevalue uninsdeletekeyifempty; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\magnet"; ValueType: string; ValueName: ""; ValueData: "URL:Magnet link"; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\magnet"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\magnet\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{#AppExe},0"; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\magnet\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"" ""%1"""; Tasks: torrents
; Windows' Default apps (#1091): BMD listed for MAGNET and .torrent, where the user picks it (a
; choice recorded there for another program stays first, and no program may change it). The
; same keys and names as win32.rs set_torrent_handlers; ApplicationName matches the
; RegisteredApplications value's name, and each association has an BMD-only ProgID. The app
; writes its description in the interface language for the user's own registration.
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.Magnet"; ValueType: string; ValueName: ""; ValueData: "URL:Magnet link"; Flags: uninsdeletekey; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.Magnet"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.Magnet\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"",0"; Tasks: torrents
Root: HKA; Subkey: "Software\Classes\BlackMarlinDownloader.Magnet\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"" ""%1"""; Tasks: torrents
Root: HKA; Subkey: "Software\BlackMarlinDownloader\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "{#AppName}"; Flags: uninsdeletekey; Tasks: torrents
Root: HKA; Subkey: "Software\BlackMarlinDownloader\Capabilities"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "Downloads files, videos and torrents"; Tasks: torrents
Root: HKA; Subkey: "Software\BlackMarlinDownloader\Capabilities"; ValueType: string; ValueName: "ApplicationIcon"; ValueData: """{app}\{#AppExe}"",0"; Tasks: torrents
Root: HKA; Subkey: "Software\BlackMarlinDownloader\Capabilities\FileAssociations"; ValueType: string; ValueName: ".torrent"; ValueData: "BlackMarlinDownloader.Torrent"; Tasks: torrents
Root: HKA; Subkey: "Software\BlackMarlinDownloader\Capabilities\UrlAssociations"; ValueType: string; ValueName: "magnet"; ValueData: "BlackMarlinDownloader.Magnet"; Tasks: torrents
Root: HKA; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "{#AppName}"; ValueData: "Software\BlackMarlinDownloader\Capabilities"; Flags: uninsdeletevalue; Tasks: torrents

[Run]
Filename: "{app}\{#HostExe}"; Parameters: "--register"; Flags: runhidden; Tasks: browser; Check: not IsAdminInstallMode
Filename: "{app}\{#HostExe}"; Parameters: "--register --all-users"; Flags: runhidden; Tasks: browser; Check: IsAdminInstallMode
Filename: "{app}\{#AppExe}"; Description: "{cm:Launch}"; Flags: nowait postinstall skipifsilent
; Update now in BMD runs this setup silently with /relaunch=1: BMD starts again once installed,
; as the user (not as the administrator an all-users update asked for).
Filename: "{app}\{#AppExe}"; Parameters: "/updated"; Flags: nowait runasoriginaluser; Check: Relaunch

[UninstallRun]
Filename: "{app}\{#HostExe}"; Parameters: "--unregister"; Flags: runhidden; RunOnceId: "UnregisterUser"; Check: not IsAdminInstallMode
Filename: "{app}\{#HostExe}"; Parameters: "--unregister --all-users"; Flags: runhidden; RunOnceId: "UnregisterAll"; Check: IsAdminInstallMode

[UninstallDelete]
Type: files; Name: "{app}\com.blackmarlindownloader.host*.json"
Type: files; Name: "{app}\store.marker"

[Code]
const
  RunningMutex = 'BlackMarlinDownloader.Running';

var
  XolverLink: TNewLinkLabel;

procedure OpenXolver(Sender: TObject; const Link: String; LinkType: TSysLinkType);
var
  ErrorCode: Integer;
begin
  ShellExecAsOriginalUser('open', '{#ProductURL}', '', '', SW_SHOWNORMAL, ewNoWait, ErrorCode);
end;

procedure InitializeWizard;
begin
  { Leave room for DPI-scaled checkbox glyphs and their captions. }
  WizardForm.TasksList.Offset := ScaleX(8);
  XolverLink := TNewLinkLabel.Create(WizardForm);
  XolverLink.Caption := '<a href="{#ProductURL}">Powered by Xolver</a>';
  XolverLink.OnLinkClick := @OpenXolver;
  XolverLink.UseVisualStyle := True;
  XolverLink.Parent := WizardForm;
  XolverLink.Left := WizardForm.ClientWidth - WizardForm.CancelButton.Left - WizardForm.CancelButton.Width;
  XolverLink.Top := WizardForm.CancelButton.Top + (WizardForm.CancelButton.Height - XolverLink.Height) div 2;
  XolverLink.Anchors := [akLeft, akBottom];
  XolverLink.Visible := False;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  XolverLink.Visible := CurPageID = wpSelectTasks;
end;

{ /relaunch=1 on the command line (BMD's Update now): start BMD again after installing. }
function Relaunch: Boolean;
begin
  Result := ExpandConstant('{param:relaunch|0}') = '1';
end;

{ /store=1 on the command line (the Microsoft Store's run of this setup, tools/installer/
  store-notes.md): the Store updates this copy, so BMD must not (it finds store.marker, see
  bmd_tools::update::Install::find). A later setup without it (Update now, a download from the
  releases page) takes the marker away: that copy is BMD's to update again. }
procedure CurStepChanged(CurStep: TSetupStep);
var
  Marker: String;
begin
  if CurStep = ssPostInstall then
  begin
    Marker := ExpandConstant('{app}\store.marker');
    if ExpandConstant('{param:store|0}') = '1' then
      SaveStringToFile(Marker, 'Installed by the Microsoft Store.' + #13#10, False)
    else
      DeleteFile(Marker);
  end;
end;

{ Ask a running BMD to save and quit, and wait up to 15 s for it. }
procedure ExitRunningApp(Exe: String);
var
  Code, Waited: Integer;
begin
  if CheckForMutexes(RunningMutex) and FileExists(Exe) then
  begin
    Exec(Exe, '/exit', '', SW_HIDE, ewWaitUntilTerminated, Code);
    Waited := 0;
    while CheckForMutexes(RunningMutex) and (Waited < 15000) do
    begin
      Sleep(250);
      Waited := Waited + 250;
    end;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  ExitRunningApp(ExpandConstant('{app}\{#AppExe}'));
  Result := '';
end;

function InitializeUninstall(): Boolean;
begin
  ExitRunningApp(ExpandConstant('{app}\{#AppExe}'));
  Result := True;
end;

{ Remove a class key only while it still points at us (another program may have taken over
  magnet links or .torrent files since). }
procedure ForgetIfOurs(Key, Ours: String);
var
  Value: String;
begin
  if RegQueryStringValue(HKA, Key + '\shell\open\command', '', Value) and (Pos(Lowercase(Ours), Lowercase(Value)) > 0) then
    RegDeleteKeyIncludingSubkeys(HKA, Key);
end;

{ Asked before the files go (the sign-ins are removed by BMD itself), the list and settings
  removed after. A silent uninstall keeps both. }
var
  RemoveData: Boolean;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Value, Data: String;
  Code: Integer;
begin
  Data := ExpandConstant('{userappdata}\bmd');
  if CurUninstallStep = usUninstall then
  begin
    ForgetIfOurs('Software\Classes\magnet', ExpandConstant('{app}\{#AppExe}'));
    if RegQueryStringValue(HKA, 'Software\Classes\.torrent', '', Value) and (Value = 'BlackMarlinDownloader.torrent') then
      RegDeleteValue(HKA, 'Software\Classes\.torrent', '');
    { Default apps (#1091): what the app registered for this user (Torrent settings' switch),
      also when this install was everyone's. }
    if RegQueryStringValue(HKCU, 'Software\RegisteredApplications', '{#AppName}', Value) and (CompareText(Value, 'Software\BlackMarlinDownloader\Capabilities') = 0) then
      RegDeleteValue(HKCU, 'Software\RegisteredApplications', '{#AppName}');
    RegDeleteKeyIncludingSubkeys(HKCU, 'Software\BlackMarlinDownloader\Capabilities');
    if RegQueryStringValue(HKCU, 'Software\Classes\BlackMarlinDownloader.Magnet\shell\open\command', '', Value) and (Pos(Lowercase(ExpandConstant('{app}\{#AppExe}')), Lowercase(Value)) > 0) then
      RegDeleteKeyIncludingSubkeys(HKCU, 'Software\Classes\BlackMarlinDownloader.Magnet');
    RemoveData := False;
    if DirExists(Data) and not UninstallSilent() then
      RemoveData := MsgBox(CustomMessage('KeepData'), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES;
    { The sign-ins BMD keeps in Windows Credential Manager (only BMD's own entries). }
    if RemoveData then
      Exec(ExpandConstant('{app}\{#AppExe}'), '--forget-sign-ins', '', SW_HIDE, ewWaitUntilTerminated, Code);
  end;
  if (CurUninstallStep = usPostUninstall) and RemoveData then
    DelTree(Data, True, True, True);
end;
