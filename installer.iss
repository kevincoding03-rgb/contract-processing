; ============================================
; 法律文书智能处理平台 - Inno Setup 安装包脚本
; ============================================
; 使用方法：
;   1. 安装 Inno Setup 6: https://jrsoftware.org/isdl.php
;   2. 用 Inno Setup Compiler 打开本文件
;   3. 按 Ctrl+F9 编译，生成的安装包在 Output\ 目录
;   或命令行: iscc.exe installer.iss
;
; 自定义图标（可选）：
;   准备一个 app.ico 放到项目根目录，然后取消下方 SetupIconFile 注释
;
; 编译前请确保本脚本与 backend\、frontend\dist\ 等目录同级
; ============================================

[Setup]
AppName=法律文书智能处理平台
AppVersion=1.0.0
AppPublisher=Legal Platform
DefaultDirName={autopf}\法律文书智能处理平台
DefaultGroupName=法律文书智能处理平台
DisableProgramGroupPage=yes
; 安装到 Program Files 需要管理员权限
PrivilegesRequired=admin

; 输出配置
OutputDir=Output
OutputBaseFilename=法律文书平台_Setup_1.0.0
; 如有自定义图标请准备 app.ico 并取消下一行注释（必须是 .ico 格式，.svg 不行）
; SetupIconFile=app.ico
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern

; 64 位安装
ArchitecturesInstallIn64BitMode=x64
ArchitecturesAllowed=x64compatible

; 允许静默安装: setup.exe /VERYSILENT /NORESTART
DisableDirPage=no

[Languages]
Name: "chinesesimp"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"

[Tasks]
Name: "desktopicon"; Description: "在桌面创建快捷方式"; GroupDescription: "附加图标:"; Flags: checkedonce
Name: "startupicon"; Description: "开机自动启动"; GroupDescription: "附加选项:"; Flags: unchecked

[Files]
; ===== 后端源码（排除 venv、__pycache__、.pyc、gitignore）=====
Source: "backend\*"; DestDir: "{app}\backend"; \
    Excludes: "venv,venv\*,venv\**\*,__pycache__,**\__pycache__,**\__pycache__\*,*.pyc,**\*.pyc,.gitignore"; \
    Flags: recursesubdirs createallsubdirs ignoreversion

; ===== 前端构建产物（只打包 dist，不要 node_modules 和源码）=====
Source: "frontend\dist\*"; DestDir: "{app}\frontend\dist"; \
    Flags: recursesubdirs createallsubdirs ignoreversion

; ===== 启动器脚本 =====
Source: "run.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "stop.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "start_app.vbs"; DestDir: "{app}"; Flags: ignoreversion
Source: "stop_app.vbs"; DestDir: "{app}"; Flags: ignoreversion

; ===== 附带文档 =====
Source: "README.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; 开始菜单 - 启动（如有 app.ico 可在 IconFilename 引用）
Name: "{group}\法律文书平台"; Filename: "{app}\start_app.vbs"; Comment: "启动法律文书智能处理平台"
; 开始菜单 - 停止
Name: "{group}\停止服务"; Filename: "{app}\stop_app.vbs"; Comment: "停止后台服务"
; 开始菜单 - 卸载
Name: "{group}\卸载法律文书平台"; Filename: "{uninstallexe}"
; 桌面快捷方式
Name: "{commondesktop}\法律文书平台"; Filename: "{app}\start_app.vbs"; Tasks: desktopicon
; 开机自启
Name: "{commonstartup}\法律文书平台"; Filename: "{app}\start_app.vbs"; Tasks: startupicon

[Run]
; 安装完成后可选立即启动（.vbs 必须用 shellexec 通过文件关联启动，否则 CreateProcess 会失败）
Filename: "{app}\start_app.vbs"; Description: "立即启动法律文书平台"; Flags: nowait postinstall skipifsilent shellexec

[UninstallRun]
; 卸载前先停止服务（用 cmd 执行 stop.bat 最可靠，避免 .vbs 在卸载上下文执行不稳）
Filename: "cmd.exe"; Parameters: "/c ""{app}\stop.bat"""; Flags: runhidden

[UninstallDelete]
; 卸载时清理整个安装目录（含运行时生成的 venv、日志、缓存）
Type: filesandordirs; Name: "{app}"

[Code]
// 安装前环境检测：提示用户需要 Python 和 Ollama
function InitializeSetup(): Boolean;
var
  ResultCode: Integer;
  HasPython: Boolean;
begin
  Result := True;

  // 检测 Python（非强制，仅提示）
  HasPython := Exec('cmd.exe', '/c py --version 2>nul || python --version 2>nul', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0);

  if not HasPython then
  begin
    if MsgBox('未检测到 Python。法律文书平台需要 Python 3.8+ 才能运行。' #13#10 #13#10 +
              '是否继续安装？（你可在安装后自行安装 Python）' #13#10 +
              '下载地址: https://www.python.org/downloads/',
              mbConfirmation, MB_YESNO) = IDNO then
      Result := False;
  end;

  // 提示 Ollama（仅提示，不阻断）
  if not Exec('cmd.exe', '/c where ollama 2>nul', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) or (ResultCode <> 0) then
  begin
    MsgBox('提示：法律分析功能依赖 Ollama 本地大模型。' #13#10 +
           '安装完成后请安装 Ollama 并拉取模型：' #13#10 +
           '  ollama pull qwen2.5:3b' #13#10 +
           '  ollama pull minicpm-v4.6:latest' #13#10 #13#10 +
           '下载地址: https://ollama.com',
           mbInformation, MB_OK);
  end;
end;

// 卸载前停止服务
function InitializeUninstall(): Boolean;
var
  ResultCode: Integer;
begin
  // 先尝试用 stop.bat 停止
  Exec(ExpandConstant('{app}\stop.bat'), '', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  // 再杀一次 8000 端口（双保险）
  Exec('cmd.exe', '/c for /f "tokens=5" %a in (''netstat -aon ^| findstr ":8000 " ^| findstr LISTENING'') do taskkill /f /pid %a', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Result := True;
end;
