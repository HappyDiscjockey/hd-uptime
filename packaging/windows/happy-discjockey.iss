; Happy Discjockey's Windows installer (Inno Setup 6).
;
; Built by .github/workflows/release.yml after tools/package-desktop.sh: PayloadDir is that folder, with the app, its
; README and LICENSE (and, for the full installer, content/). The installer asks where songs, presets and samples go,
; anywhere on disk, and writes that choice with `happy-discjockey --set-data-dir` as the user who installed it.
;
;   ISCC.exe /DMyAppVersion=0.9.0 /DPayloadDir=<packaged folder> /DWithSounds=1 ^
;            /DOutputBaseFilename=happy-discjockey-v0.9.0-windows-x86_64-setup happy-discjockey.iss

#ifndef MyAppVersion
  #define MyAppVersion "0.9.0"
#endif
#ifndef PayloadDir
  #define PayloadDir "..\..\dist\happy-discjockey"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif
#ifndef OutputBaseFilename
  #define OutputBaseFilename "happy-discjockey-setup"
#endif
#ifndef WithSounds
  #define WithSounds 0
#endif
#ifndef MyArch
  #define MyArch "x64compatible"
#endif

[Setup]
; A stable AppId: updates replace an install instead of sitting beside it.
AppId={{D49E6931-79CA-471C-AEC4-AD41B478A04F}
AppName=Happy Discjockey
AppVersion={#MyAppVersion}
AppVerName=Happy Discjockey {#MyAppVersion}
AppPublisher=Happy Discjockey
AppPublisherURL=https://happydiscjockey.my.id
AppSupportURL=https://happydiscjockey.my.id
AppUpdatesURL=https://happydiscjockey.my.id/downloads.html
DefaultDirName={autopf}\Happy Discjockey
DefaultGroupName=Happy Discjockey
DisableProgramGroupPage=yes
; A per-user install: no UAC, and the data-folder choice belongs to the user who runs the installer.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog commandline
ArchitecturesAllowed={#MyArch}
ArchitecturesInstallIn64BitMode={#MyArch}
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=happy-discjockey.ico
UninstallDisplayIcon={app}\happy-discjockey.exe
LicenseFile=..\..\LICENSE
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
UsePreviousAppDir=yes
UsePreviousTasks=yes
VersionInfoVersion={#MyAppVersion}
VersionInfoCompany=Happy Discjockey
VersionInfoDescription=Happy Discjockey installer
VersionInfoProductName=Happy Discjockey
VersionInfoProductVersion={#MyAppVersion}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\..\THIRD_PARTY_NOTICES.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\PRIVACY.md"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

[Icons]
Name: "{group}\Happy Discjockey"; Filename: "{app}\happy-discjockey.exe"
Name: "{group}\Happy Discjockey on the web"; Filename: "https://happydiscjockey.my.id"
Name: "{group}\Uninstall Happy Discjockey"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Happy Discjockey"; Filename: "{app}\happy-discjockey.exe"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Happy Discjockey"; ValueType: string; ValueName: "DataDir"; ValueData: "{code:GetDataDir}"; Flags: uninsdeletevalue

[Run]
; The choice the wizard made, for the next start. `runasoriginaluser` keeps it with the user, not an elevated account.
Filename: "{app}\happy-discjockey.exe"; Parameters: "--set-data-dir ""{code:GetDataDir}"""; Flags: runasoriginaluser nowait skipifsilent; StatusMsg: "Choosing the data folder..."
Filename: "{app}\happy-discjockey.exe"; Description: "{cm:LaunchProgram,Happy Discjockey}"; Flags: nowait postinstall skipifsilent unchecked

[Code]
var
  DataDirPage: TInputDirWizardPage;

procedure InitializeWizard();
var
  Previous: String;
begin
  DataDirPage := CreateInputDirPage(wpSelectDir,
    'Data folder',
    'Where should Happy Discjockey keep songs, presets and samples?',
    'Choose any folder on this computer, on any disk. It may exist already; Happy Discjockey creates it otherwise.',
    False, '');
  DataDirPage.Add('Data folder:');
  Previous := '';
  if RegQueryStringValue(HKCU, 'Software\Happy Discjockey', 'DataDir', Previous) and (Previous <> '') then
    DataDirPage.Values[0] := Previous
  else
    DataDirPage.Values[0] := ExpandConstant('{userdocs}\Happy Discjockey');
end;

function GetDataDir(Param: String): String;
var
  Value: String;
begin
  Value := Trim(DataDirPage.Values[0]);
  // A trailing backslash would escape the closing quote on the command line below.
  while (Length(Value) > 3) and (Value[Length(Value)] = '\') do
    Delete(Value, Length(Value), 1);
  Result := Value;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = DataDirPage.ID then
  begin
    if Trim(DataDirPage.Values[0]) = '' then
    begin
      MsgBox('Choose a data folder.', mbError, MB_OK);
      Result := False;
    end;
  end;
end;
