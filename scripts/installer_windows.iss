[Setup]
AppId=dev.scrcpyconnect.scrcpy_connect
AppName=Fscrcpy
AppVersion={#AppVersion}
AppPublisher=Fscrcpy contributors
ArchitecturesAllowed={#TargetArch}
ArchitecturesInstallIn64BitMode={#TargetArch}
DefaultDirName={localappdata}\Programs\Fscrcpy
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\Fscrcpy.exe
Compression=lzma2
SolidCompression=yes
SetupIconFile=..\app\windows\runner\resources\app_icon.ico

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#Bundle}\*"; DestDir: "{app}"; Excludes: "scrcpy_connect.exe"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Fscrcpy"; Filename: "{app}\Fscrcpy.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\Fscrcpy"; Filename: "{app}\Fscrcpy.exe"; WorkingDir: "{app}"; Tasks: desktopicon
