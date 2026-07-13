@echo off
chcp 65001 >nul 2>&1
title 法律文书智能处理平台 - 服务
cd /d "%~dp0"

:: SILENT 由 start_app.vbs 传入：出错时弹窗而非 pause 卡死
set "SILENT=%1"
set "LOG=%~dp0startup.log"

call :log ============================================
call :log 法律文书智能处理平台 - 启动于 %date% %time%
call :log ============================================

:: 1. 查找 Python（优先 py launcher，其次 python）
set "PY="
where py >nul 2>&1 && set "PY=py"
if "%PY%"=="" where python >nul 2>&1 && set "PY=python"
if "%PY%"=="" (
    call :fatal "未找到 Python，请安装 Python 3.8+ 并加入 PATH。https://www.python.org/downloads/"
    exit /b 1
)
call :log [1/8] Python 就绪: %PY%

:: 2. 创建 venv（若不存在或不完整）
:: 用 activate.bat 是否存在判断 venv 完整性（比 python.exe 更直接）
if not exist "backend\venv\Scripts\activate.bat" (
    :: 清理残留的不完整 venv 目录
    if exist "backend\venv" (
        call :log [清理] 发现残留的不完整 venv，正在删除...
        rmdir /s /q "backend\venv"
    )
    call :log [初始化] 正在创建 Python 虚拟环境，首次需要联网，请稍候...
    call :log [调试] Python: %PY%
    %PY% --version 1>>"%LOG%" 2>&1
    %PY% -m venv backend\venv
    if errorlevel 1 (
        call :fatal "venv 创建失败。常见原因：1) Microsoft Store 版 Python 受限（请用 python.org 官方版）2) 路径含特殊字符 3) 权限不足。可手动尝试：%PY% -m venv backend\venv"
        exit /b 1
    )
)
:: 创建后再次确认 activate.bat 存在
if not exist "backend\venv\Scripts\activate.bat" (
    call :fatal "venv 异常：backend\venv\Scripts\activate.bat 仍不存在。可手动尝试：%PY% -m venv backend\venv"
    exit /b 1
)
call :log [2/8] venv 就绪

:: 3. 激活 venv 并安装依赖（用标记文件避免部分安装被跳过）
call backend\venv\Scripts\activate.bat
python -m pip install --quiet --upgrade pip >nul 2>&1
if not exist "backend\venv\.deps_installed" (
    call :log [初始化] 正在安装后端依赖，首次需要联网，请稍候...
    python -m pip install -r backend\requirements.txt
    if errorlevel 1 (
        call :fatal "依赖安装失败，请检查网络。可手动执行：pip install -r backend\requirements.txt"
        exit /b 1
    )
    echo ok > "backend\venv\.deps_installed"
    call :log [完成] 依赖安装完成
)
call :log [3/8] 后端依赖就绪

:: 4. 确保 .env 存在（直接生成默认配置，无需 .env.example）
if not exist "backend\.env" (
    call :log [初始化] 正在生成 backend\.env 默认配置...
    (
        echo # 环境变量配置 - 按需修改
        echo.
        echo # AI 模型配置（Ollama 默认地址）
        echo LEGAL_MODEL_BASE_URL=http://localhost:11434/v1
        echo LEGAL_MODEL_NAME=qwen2.5:3b
        echo LEGAL_MODEL_API_KEY=ollama
        echo # 视觉模型（用于图片 OCR，需单独拉取：ollama pull minicpm-v4.6:latest）
        echo LEGAL_VISION_MODEL_NAME=minicpm-v4.6:latest
        echo.
        echo # Supabase 配置（留空则不启用历史记录功能）
        echo SUPABASE_URL=
        echo SUPABASE_KEY=
    ) > "backend\.env"
    call :log [提示] 已生成 backend\.env，如需启用历史记录功能请编辑它配置 Supabase
)
call :log [4/8] 配置就绪

:: 5. 检查 Ollama（法律分析依赖本地大模型）
where ollama >nul 2>&1
if errorlevel 1 (
    call :log [警告] 未找到 Ollama，法律分析功能将不可用！请安装 Ollama 并拉取模型：ollama pull qwen2.5:3b
) else (
    powershell -Command "try { Invoke-WebRequest -Uri 'http://localhost:11434/api/tags' -UseBasicParsing -TimeoutSec 2 > $null; exit 0 } catch { exit 1 }" >nul 2>&1
    if errorlevel 1 (
        call :log [警告] Ollama 未运行，正在启动...
        start "" ollama serve
        timeout /t 3 /nobreak >nul
    )
)
call :log [5/8] Ollama 检查完成

:: 6. 释放 8000 端口（杀掉残留进程）
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":8000 " ^| findstr "LISTENING"') do taskkill /f /pid %%a >nul 2>&1
call :log [6/8] 8000 端口就绪

:: 7. 执行启动清理
if exist "backend\_startup_cleanup.py" (
    python "backend\_startup_cleanup.py" >nul 2>&1
)
call :log [7/8] 启动清理完成

:: 8. 启动服务（后端同时托管前端，单端口 8000）
call :log [8/8] 正在启动服务: http://localhost:8000

:: 2 秒后打开浏览器
start "" /b cmd /c "timeout /t 2 /nobreak >nul && start http://localhost:8000"

:: 前台运行 uvicorn（关闭进程即停止服务）
cd /d "%~dp0backend"
python -m uvicorn api.index:app --host 0.0.0.0 --port 8000
goto :eof

:: ============ 子过程 ============
:log
echo %*>>"%LOG%"
echo %*
goto :eof

:fatal
:: 致命错误：静默模式弹窗，否则 pause
echo [错误] %*>>"%LOG%"
echo [错误] %*
if "%SILENT%"=="silent" (
    mshta "javascript:new ActiveXObject('WScript.Shell').Popup('%~1',0,'法律文书智能处理平台 - 启动失败',16);close()"
) else (
    pause
)
goto :eof
