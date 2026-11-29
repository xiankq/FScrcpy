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

[InstallDelete]
; Preview 6 及更早的程序叫 Interconnect。同一 AppId 会覆盖安装到原目录，先删掉旧程序和旧快捷方式，免得旧入口继续启动旧版。
Type: files; Name: "{app}\Interconnect.exe"
Type: files; Name: "{autoprograms}\Interconnect.lnk"
Type: files; Name: "{autodesktop}\Interconnect.lnk"

[Icons]
Name: "{autoprograms}\Fscrcpy"; Filename: "{app}\Fscrcpy.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\Fscrcpy"; Filename: "{app}\Fscrcpy.exe"; WorkingDir: "{app}"; Tasks: desktopicon
