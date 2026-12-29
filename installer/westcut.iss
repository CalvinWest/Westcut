; Westcut installer (Inno Setup 6). Built by .github/workflows/build-package.yml:
;   ISCC /DAppVersion=20261229-abc1234 /DSourceDir=..\westcut-x64_20261229-abc1234 installer\westcut.iss
; Paths are relative to this file.

#ifndef AppVersion
  #define AppVersion "dev"
#endif
#ifndef SourceDir
  #define SourceDir "..\westcut-x64"
#endif

[Setup]
AppId={{8F3C2A61-5B7E-4C1D-9A0E-6D2B7F4E9C13}
AppName=Westcut
AppVersion={#AppVersion}
AppVerName=Westcut {#AppVersion}
AppPublisher=Calvin West
AppPublisherURL=https://github.com/CalvinWest/Westcut
AppSupportURL=https://github.com/CalvinWest/Westcut/issues
AppUpdatesURL=https://github.com/CalvinWest/Westcut/releases
AppComments=Fast image viewer with video crop and trim. Based on qimgv by easymodo.
DefaultDirName={autopf}\Westcut
DisableProgramGroupPage=yes
UninstallDisplayName=Westcut
UninstallDisplayIcon={app}\westcut.exe
SetupIconFile=..\qimgv\res\icons\common\logo\app\qimgv.ico
LicenseFile=..\LICENSE
OutputDir=..
OutputBaseFilename=Westcut-Setup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Per-user install (%LOCALAPPDATA%\Programs\Westcut): no admin prompt to
; install or update. A previous machine-wide install is removed (see [Code]).
PrivilegesRequired=lowest
ChangesAssociations=yes
CloseApplications=yes
RestartApplications=no
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; clear out files from the previous version (settings live in %APPDATA%\Westcut)
Type: files; Name: "{app}\*.dll"
Type: files; Name: "{app}\westcut.exe"
Type: files; Name: "{app}\mpv.exe"
Type: files; Name: "{app}\ffmpeg.exe"
Type: files; Name: "{app}\ffprobe.exe"
Type: filesandordirs; Name: "{app}\imageformats"
Type: filesandordirs; Name: "{app}\platforms"
Type: filesandordirs; Name: "{app}\plugins"
Type: filesandordirs; Name: "{app}\styles"
Type: filesandordirs; Name: "{app}\iconengines"
Type: filesandordirs; Name: "{app}\printsupport"
Type: filesandordirs; Name: "{app}\translations"
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "portable.txt,conf,cache,thumbnails"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Westcut"; Filename: "{app}\westcut.exe"
Name: "{autodesktop}\Westcut"; Filename: "{app}\westcut.exe"; Tasks: desktopicon

[Registry]
; File types: Westcut shows up under "Open with" and in Settings > Default apps.
; Windows doesn't let installers take over defaults; the user confirms them there.
Root: HKA; Subkey: "Software\Classes\Westcut.Image"; ValueType: string; ValueName: ""; ValueData: "Westcut image"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Westcut.Image\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\westcut.exe,0"
Root: HKA; Subkey: "Software\Classes\Westcut.Image\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\westcut.exe"" ""%1"""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".jpg"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.jpg\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".jpg"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".jpeg"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.jpeg\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".jpeg"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".jfif"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.jfif\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".jfif"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".jpe"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.jpe\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".jpe"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".png"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.png\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".png"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".gif"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.gif\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".gif"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".webp"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.webp\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".webp"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".bmp"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.bmp\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".bmp"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dib"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.dib\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".dib"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".tif"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.tif\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".tif"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".tiff"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.tiff\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".tiff"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".avif"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.avif\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".avif"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".heic"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.heic\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".heic"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".heif"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.heif\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".heif"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".jxl"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.jxl\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".jxl"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".jp2"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.jp2\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".jp2"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".svg"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.svg\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".svg"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ico"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.ico\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".ico"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".tga"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.tga\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".tga"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".psd"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.psd\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".psd"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".exr"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.exr\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".exr"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dds"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.dds\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".dds"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".qoi"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.qoi\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".qoi"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".apng"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.apng\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".apng"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".cr2"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.cr2\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".cr2"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".cr3"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.cr3\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".cr3"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".crw"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.crw\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".crw"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".nef"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.nef\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".nef"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".nrw"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.nrw\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".nrw"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".arw"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.arw\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".arw"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".srf"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.srf\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".srf"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".sr2"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.sr2\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".sr2"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".dng"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.dng\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".dng"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".orf"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.orf\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".orf"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".rw2"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.rw2\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".rw2"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".raf"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.raf\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".raf"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".pef"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.pef\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".pef"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".srw"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.srw\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".srw"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".x3f"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.x3f\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".x3f"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".raw"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.raw\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".raw"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".rwl"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.rwl\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".rwl"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".3fr"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.3fr\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".3fr"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".erf"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.erf\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".erf"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".kdc"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.kdc\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".kdc"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mrw"; ValueData: "Westcut.Image"
Root: HKA; Subkey: "Software\Classes\.mrw\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Image"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mrw"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\Westcut.Video"; ValueType: string; ValueName: ""; ValueData: "Westcut video"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Westcut.Video\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\westcut.exe,0"
Root: HKA; Subkey: "Software\Classes\Westcut.Video\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\westcut.exe"" ""%1"""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mp4"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.mp4\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mp4"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".m4v"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.m4v\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".m4v"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mov"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.mov\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mov"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mkv"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.mkv\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mkv"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".webm"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.webm\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".webm"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".avi"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.avi\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".avi"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".wmv"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.wmv\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".wmv"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".flv"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.flv\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".flv"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".3gp"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.3gp\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".3gp"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".3g2"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.3g2\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".3g2"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mpg"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.mpg\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mpg"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mpeg"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.mpeg\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mpeg"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".m2v"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.m2v\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".m2v"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ts"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.ts\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".ts"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".mts"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.mts\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".mts"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".m2ts"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.m2ts\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".m2ts"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".vob"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.vob\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".vob"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut\Capabilities\FileAssociations"; ValueType: string; ValueName: ".ogv"; ValueData: "Westcut.Video"
Root: HKA; Subkey: "Software\Classes\.ogv\OpenWithProgids"; ValueType: string; ValueName: "Westcut.Video"; ValueData: ""; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\SupportedTypes"; ValueType: string; ValueName: ".ogv"; ValueData: ""
Root: HKA; Subkey: "Software\Westcut"; ValueType: string; ValueName: ""; ValueData: ""; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Westcut\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "Westcut"
Root: HKA; Subkey: "Software\Westcut\Capabilities"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "Fast image viewer with video crop and trim"
Root: HKA; Subkey: "Software\Westcut\Capabilities"; ValueType: string; ValueName: "ApplicationIcon"; ValueData: "{app}\westcut.exe,0"
Root: HKA; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "Westcut"; ValueData: "Software\Westcut\Capabilities"; Flags: uninsdeletevalue
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe"; ValueType: string; ValueName: "FriendlyAppName"; ValueData: "Westcut"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\Applications\westcut.exe\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\westcut.exe"" ""%1"""

[Run]
Filename: "ms-settings:defaultapps?registeredAppUser=Westcut"; Description: "Make Westcut the default app for photos and videos"; Flags: shellexec postinstall skipifsilent nowait
Filename: "{app}\westcut.exe"; Description: "Start Westcut"; Flags: postinstall skipifsilent nowait unchecked
; In-app updates run this installer with /SILENT /relaunch=1 [/open=<file>]:
; reopen Westcut afterwards, with the file that was being viewed.
Filename: "{app}\westcut.exe"; Parameters: """{param:open|}"""; Flags: nowait skipifnotsilent; Check: RelaunchWithFile
Filename: "{app}\westcut.exe"; Flags: nowait skipifnotsilent; Check: RelaunchWithoutFile

[UninstallDelete]
Type: filesandordirs; Name: "{app}\cache"
Type: filesandordirs; Name: "{app}\thumbnails"

[Code]
function RelaunchRequested(): Boolean;
begin
  Result := ExpandConstant('{param:relaunch|0}') = '1';
end;

function RelaunchWithFile(): Boolean;
begin
  Result := RelaunchRequested() and (ExpandConstant('{param:open|}') <> '');
end;

function RelaunchWithoutFile(): Boolean;
begin
  Result := RelaunchRequested() and (ExpandConstant('{param:open|}') = '');
end;

// Earlier Westcut installers installed machine-wide (Program Files, admin).
// Remove that copy so there's only one Westcut; Windows asks for permission
// once, because that uninstaller needs admin rights. Settings are kept
// (they live in %APPDATA%\Westcut either way).
procedure RemoveMachineWideInstall();
var
  Key, Uninstaller: String;
  ResultCode: Integer;
begin
  Key := 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{8F3C2A61-5B7E-4C1D-9A0E-6D2B7F4E9C13}_is1';
  if not RegQueryStringValue(HKLM64, Key, 'UninstallString', Uninstaller) then
    if not RegQueryStringValue(HKLM32, Key, 'UninstallString', Uninstaller) then
      exit;
  Uninstaller := RemoveQuotes(Uninstaller);
  if not FileExists(Uninstaller) then
    exit;
  if not WizardSilent() then
    MsgBox('Westcut is moving to a per-user install, so future updates won''t need admin rights.' + #13#10 + #13#10 +
           'The previous copy in Program Files will be removed now. Windows will ask for permission once.' + #13#10 +
           'Your settings are kept.', mbInformation, MB_OK);
  if not ShellExec('runas', Uninstaller, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_SHOW, ewWaitUntilTerminated, ResultCode) then
    Log('Could not remove the machine-wide install: ' + SysErrorMessage(ResultCode));
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
    RemoveMachineWideInstall();
end;
