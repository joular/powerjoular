; Installer of PowerJoular for Windows: the full edition, with the Energy Meter Interface, PawnIO and Hubblo support
; Compiled with Inno Setup 6.5.2 or newer (7 as well), the first to take PNG images, by the build workflow (windows job) or by hand from the repository's root:
;   iscc /DAppVersion=2.0.0 installer\inno\powerjoular.iss
; It packs bin\powerjoular.exe, or the binary given with /DSourceExe=<path>, and writes bin\powerjoular-<version>-setup-windows-amd64.exe
;
; Installs for the current user by default, without admin rights, in %LOCALAPPDATA%\Programs\PowerJoular,
; or for all users in C:\Program Files\PowerJoular (chosen in a dialog, or with /CURRENTUSER or /ALLUSERS)
; Adds the install folder to the PATH of the user, or of the system for all users, and takes it out again on uninstall
; Installs no driver: PawnIO and Hubblo's driver come with their own installers

#ifndef AppVersion
  #error Give the version, as in alire.toml: iscc /DAppVersion=2.0.0 installer\inno\powerjoular.iss
#endif

#ifndef SourceExe
  #define SourceExe "..\..\bin\powerjoular.exe"
#endif

; Windows wants four numbers in the setup's version information: 2.0.0-rc-1 gives 2.0.0
#define NumericVersion AppVersion
#if Pos("-", AppVersion) > 0
  #define NumericVersion Copy(AppVersion, 1, Pos("-", AppVersion) - 1)
#endif

[Setup]
; Never change the AppId: it is how a new version finds the one installed, to upgrade it in place
AppId={{E448E4CB-CAF5-4D34-BB9F-5A054F03B79E}
AppName=PowerJoular
AppVersion={#AppVersion}
AppVerName=PowerJoular {#AppVersion}
AppPublisher=Adel Noureddine
AppPublisherURL=https://www.noureddine.org/research/joular/powerjoular
AppSupportURL=https://github.com/joular/powerjoular/issues
AppUpdatesURL=https://github.com/joular/powerjoular/releases
AppCopyright=Copyright (c) 2020-2026, Adel Noureddine
VersionInfoVersion={#NumericVersion}
VersionInfoProductName=PowerJoular
VersionInfoDescription=PowerJoular installer

; {autopf} is %LOCALAPPDATA%\Programs for the current user, C:\Program Files for all users
DefaultDirName={autopf}\PowerJoular
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline dialog

; 64-bit Windows 10 and 11 on Intel and AMD processors, the only ones with RAPL: not Windows on ARM
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
MinVersion=10.0

; Tells the open programs, Explorer first, that PATH changed, at the end of the install and of the uninstall
ChangesEnvironment=yes

UninstallDisplayName=PowerJoular
UninstallDisplayIcon={app}\powerjoular.exe

OutputDir=..\..\bin
OutputBaseFilename=powerjoular-{#AppVersion}-setup-windows-amd64
Compression=lzma2/max
SolidCompression=yes

; The icon of the Microsoft Store package, in the setup program, and the logo at the top of the wizard pages
; powerjoular.exe carries the same icon (src/windows/powerjoular.rc), so its Start menu entry and Settings, Apps show it too
; The logo comes in the sizes of 100%, 150% and 250% scaling: Setup picks the one that fits the screen
SetupIconFile=..\..\src\windows\powerjoular.ico
WizardSmallImageFile=wizard-small-58.png,wizard-small-97.png,wizard-small-159.png
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "addtopath"; Description: "Add PowerJoular to the PATH, to run powerjoular from any terminal"

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; DestName: "powerjoular.exe"; Flags: ignoreversion
Source: "..\..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

; Started from the Start menu, with no argument, PowerJoular opens in a window of its own and shows the whole screen view
[Icons]
Name: "{autoprograms}\PowerJoular"; Filename: "{app}\powerjoular.exe"; Comment: "Monitor the power consumption of the CPU, GPU, a process or an application"

[Run]
Filename: "{app}\powerjoular.exe"; Description: "Start PowerJoular"; Flags: postinstall nowait skipifsilent unchecked runasoriginaluser

[Code]

// PATH of the user (HKCU) for an install for the current user, of the system (HKLM) for all users
const
    UserEnvironmentKey = 'Environment';
    SystemEnvironmentKey = 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment';

function EnvironmentRoot: Integer;
begin
    if IsAdminInstallMode then
        Result := HKEY_LOCAL_MACHINE
    else
        Result := HKEY_CURRENT_USER;
end;

function EnvironmentKey: String;
begin
    if IsAdminInstallMode then
        Result := SystemEnvironmentKey
    else
        Result := UserEnvironmentKey;
end;

// One folder of PATH against another: case, quotes, spaces around and a trailing backslash left aside
function SameFolder(Entry, Folder: String): Boolean;
begin
    Result := CompareText(RemoveBackslashUnlessRoot(RemoveQuotes(Trim(Entry))),
                          RemoveBackslashUnlessRoot(Folder)) = 0;
end;

// PATH without Folder, every other entry kept as it is and in its place; Found says whether Folder was in it
function PathWithout(Path, Folder: String; var Found: Boolean): String;
var
    Rest, Entry: String;
    Separator: Integer;
    First: Boolean;
begin
    Result := '';
    Found := False;
    First := True;
    Rest := Path + ';';

    while Rest <> '' do
    begin
        Separator := Pos(';', Rest);
        Entry := Copy(Rest, 1, Separator - 1);
        Delete(Rest, 1, Separator);

        if SameFolder(Entry, Folder) then
            Found := True
        else
        begin
            if not First then
                Result := Result + ';';
            Result := Result + Entry;
            First := False;
        end;
    end;
end;

// Read and written as they are, so the %VARIABLES% of PATH stay unexpanded, and written back as REG_EXPAND_SZ
procedure AddToPath(Folder: String);
var
    Path: String;
    Found: Boolean;
begin
    if not RegQueryStringValue(EnvironmentRoot, EnvironmentKey, 'Path', Path) then
        Path := '';

    PathWithout(Path, Folder, Found);
    if Found then
        Exit;

    if (Path <> '') and (Copy(Path, Length(Path), 1) <> ';') then
        Path := Path + ';';

    if not RegWriteExpandStringValue(EnvironmentRoot, EnvironmentKey, 'Path', Path + Folder) then
        Log('Could not add ' + Folder + ' to PATH');
end;

procedure RemoveFromPath(Folder: String);
var
    Path, NewPath: String;
    Found: Boolean;
begin
    if not RegQueryStringValue(EnvironmentRoot, EnvironmentKey, 'Path', Path) then
        Exit;

    NewPath := PathWithout(Path, Folder, Found);
    if Found then
        if not RegWriteExpandStringValue(EnvironmentRoot, EnvironmentKey, 'Path', NewPath) then
            Log('Could not take ' + Folder + ' out of PATH');
end;

// PATH follows the task, also when an upgrade unticks it
procedure CurStepChanged(CurStep: TSetupStep);
begin
    if CurStep = ssPostInstall then
    begin
        if WizardIsTaskSelected('addtopath') then
            AddToPath(ExpandConstant('{app}'))
        else
            RemoveFromPath(ExpandConstant('{app}'));
    end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
    if CurUninstallStep = usUninstall then
        RemoveFromPath(ExpandConstant('{app}'));
end;
