[Setup]
AppId=com.fscrcpy.app
AppName=FScrcpy
AppVersion={#AppVersion}
AppPublisher=FScrcpy contributors
ArchitecturesAllowed={#TargetArch}
ArchitecturesInstallIn64BitMode={#TargetArch}
DefaultDirName={localappdata}\Programs\FScrcpy
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\FScrcpy.exe
Compression=lzma2
SolidCompression=yes
SetupIconFile=..\app\windows\runner\resources\app_icon.ico

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#Bundle}\*"; DestDir: "{app}"; Excludes: "scrcpy_connect.exe"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\FScrcpy"; Filename: "{app}\FScrcpy.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\FScrcpy"; Filename: "{app}\FScrcpy.exe"; WorkingDir: "{app}"; Tasks: desktopicon
