; ============================================================
; 法律文书智能处理平台 - Inno Setup 安装包脚本 v1.2
; ============================================================
; 使用方法：
;   1. 安装 Inno Setup 6: https://jrsoftware.org/isdl.php
;   2. 双击 build.bat 或在 Inno Setup Compiler 中打开本文件按 Ctrl+F9
;   3. 生成的安装包在 Output\ 目录
; ============================================================

#define AppName "法律文书智能处理平台"
#define AppNameEn "LegalDocAI"
#define AppVersion "1.0.0"
#define AppPublisher "LegalDocAI"
#define AppExeName "start_app.vbs"
#define AppIcon "frontend\public\vite.ico"

[Setup]
; 基本信息
AppId={{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://github.com/legaldoc-ai
AppSupportURL=https://github.com/legaldoc-ai
AppUpdatesURL=https://github.com/legaldoc-ai

; 默认安装路径：用户文档目录（避免 Program Files 权限问题，Python venv 需要写入权限）
DefaultDirName={userdocs}\{#AppNameEn}
DefaultGroupName={#AppName}

; 输出设置
OutputDir=Output
OutputBaseFilename=法律文书平台_Setup_{#AppVersion}
SetupIconFile={#AppIcon}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern

; 权限（不用 admin，避免 venv 写入问题）
PrivilegesRequired=lowest

; 卸载
UninstallDisplayIcon={app}\{#AppIcon}

; 许可协议（可选，没有则注释掉）
; LicenseFile=LICENSE.txt

[Languages]
; 默认英文（兼容所有版本 Inno Setup）
Name: "english"; MessagesFile: "compiler:Default.isl"
; 简体中文（项目内置，跨机器可移植）
Name: "chinesesimplified"; MessagesFile: "Languages\ChineseSimplified.isl"

[Messages]
; 英文安装界面自定义文本
english.WelcomeLabel2=This will install {#AppName} v{#AppVersion} on your computer.%n%nPrerequisites:%n  - Python 3.8+ (must be in PATH)%n  - Ollama (with qwen2.5 and minicpm-v models pulled)%n%nThe installer will NOT install these for you.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "autostart"; Description: "开机自动启动"; GroupDescription: "启动选项:"; Flags: unchecked

[Files]
; 后端
Source: "backend\*"; DestDir: "{app}\backend"; Excludes: "venv,__pycache__,.env,*.pyc,.deps_installed"; Flags: ignoreversion recursesubdirs createallsubdirs
; 前端（包含 dist 构建产物）
Source: "frontend\*"; DestDir: "{app}\frontend"; Excludes: "node_modules,__pycache__,.env"; Flags: ignoreversion recursesubdirs createallsubdirs
; SQL
Source: "supabase_init.sql"; DestDir: "{app}"; Flags: ignoreversion
; 启动脚本
Source: "run.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "stop.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "start_app.vbs"; DestDir: "{app}"; Flags: ignoreversion
Source: "stop_app.vbs"; DestDir: "{app}"; Flags: ignoreversion
; 测试文件
Source: "test_contract.txt"; DestDir: "{app}"; Flags: ignoreversion
; 语言文件（用于卸载时显示中文）
Source: "Languages\ChineseSimplified.isl"; DestDir: "{app}\Languages"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppIcon}"
Name: "{group}\停止服务"; Filename: "{app}\stop_app.vbs"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; IconFilename: "{app}\{#AppIcon}"; Tasks: desktopicon

[Run]
; 安装完成后启动程序（shellexec 用于 .vbs 文件）
Filename: "{app}\{#AppExeName}"; Description: "立即启动 {#AppName}"; Flags: shellexec nowait postinstall skipifsilent

[Registry]
; 开机自启
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "{#AppNameEn}"; ValueData: """{app}\{#AppExeName}"""; Flags: uninsdeletevalue; Tasks: autostart

[UninstallRun]
; 卸载前先停止服务
Filename: "{app}\stop.bat"; Flags: shellexec runminimized

[UninstallDelete]
; 卸载后清理整个目录（包括 venv、.env、日志等运行时生成的文件）
Type: filesandordirs; Name: "{app}"

[Code]
function InitializeSetup(): Boolean;
var
  ResultCode: Integer;
  PythonFound: Boolean;
  OllamaFound: Boolean;
  Msg: String;
begin
  Result := True;
  PythonFound := False;
  OllamaFound := False;

  // 检测 Python
  if Exec('py', '--version', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
    PythonFound := (ResultCode = 0);
  if not PythonFound then
  begin
    if Exec('python', '--version', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      PythonFound := (ResultCode = 0);
  end;

  // 检测 Ollama
  if Exec('ollama', '--version', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
    OllamaFound := (ResultCode = 0);

  // 构建提示信息
  Msg := '';
  if not PythonFound then
    Msg := Msg + '  [缺少] Python 3.8+ 未安装或未加入 PATH' #13#10;
  if not OllamaFound then
    Msg := Msg + '  [缺少] Ollama 未安装' #13#10;

  if Msg <> '' then
  begin
    Msg := '检测到以下前置条件未满足：' #13#10#13#10 + Msg + #13#10 +
           '程序仍可安装，但启动后部分功能不可用。' #13#10#13#10 +
           '是否继续安装？';
    Result := (MsgBox(Msg, mbConfirmation, MB_YESNO) = IDYES);
  end;
end;
