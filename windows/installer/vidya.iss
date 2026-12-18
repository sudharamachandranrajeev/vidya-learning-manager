; Vidya for Windows: Inno Setup script. The release workflow builds the app
; (flutter build windows) and compiles this with
;   iscc /DAppVersion=0.1.0 windows\installer\vidya.iss
; Installs for the current user by default (no admin prompt). Uninstalling
; leaves the encrypted data in %APPDATA%\Vidya alone.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#define Release "..\..\build\windows\x64\runner\Release"

[Setup]
; Own id: until now it wrongly shared Udyoga's, so Windows treated the apps as one.
AppId={{84D33EF5-7087-46D6-9977-5856CA367B3A}
AppName=Vidya
AppVersion={#AppVersion}
AppVerName=Vidya {#AppVersion}
AppPublisher=Rajeev Sudharamachandran
DefaultDirName={autopf}\Vidya
DefaultGroupName=Vidya
DisableProgramGroupPage=yes
OutputDir=..\..\build\installer
OutputBaseFilename=Vidya-{#AppVersion}-windows-x64-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\vidya.exe
UninstallDisplayName=Vidya
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
CloseApplications=force
RestartApplications=no
CloseApplicationsFilter=*.exe,*.dll
; Windows 10 1809 or later (and Windows 11)
MinVersion=10.0.17763

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#Release}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Vidya"; Filename: "{app}\vidya.exe"; Comment: "Learning and knowledge"
Name: "{autodesktop}\Vidya"; Filename: "{app}\vidya.exe"; Tasks: desktopicon

[Registry]
; Windows notification identity (Brahma.Vidya in lib/app/reminders.dart). The app
; writes these on first use; the uninstaller removes them, leaving nothing behind.
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\Brahma.Vidya"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\PushNotifications\Backup\Brahma.Vidya"; Flags: uninsdeletekey

[Run]
Filename: "{app}\vidya.exe"; Description: "{cm:LaunchProgram,Vidya}"; Flags: nowait postinstall skipifsilent

[Code]
const
  OldKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{55825A17-B296-4ED6-A66E-84FB1F5A100C}_is1';

{ Older versions installed under an id shared with other Brahma apps, often
  into another app's folder. Remove only what is Vidya's: its old exe, and
  the old uninstall entry when it still names this app (its uninstaller would
  delete the whole shared folder). Other apps' files are left alone. }
procedure RemoveOld(Root: Integer);
var
  Name, Dir: String;
begin
  if RegQueryStringValue(Root, OldKey, 'DisplayName', Name) and (Name = 'Vidya') then
  begin
    if RegQueryStringValue(Root, OldKey, 'InstallLocation', Dir) then
      DeleteFile(AddBackslash(Dir) + 'vidya.exe');
    RegDeleteKeyIncludingSubkeys(Root, OldKey);
  end;
end;

procedure StopRunningVidya;
var
  Code: Integer;
begin
  if Exec(ExpandConstant('{sys}\cmd.exe'),
          '/C tasklist /FI "IMAGENAME eq vidya.exe" /NH | find /I "vidya.exe" >nul',
          '', SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0) then
  begin
    Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM vidya.exe',
         '', SW_HIDE, ewWaitUntilTerminated, Code);
    Sleep(500);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  StopRunningVidya;
  Result := '';
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
  begin
    StopRunningVidya;
    RemoveOld(HKCU);
    if IsAdminInstallMode then RemoveOld(HKLM);
  end;
end;
