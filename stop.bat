@echo off
:: Stop Legal Platform service
:: Kill process on port 8000
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":8000 " ^| findstr "LISTENING"') do taskkill /f /pid %%a >nul 2>&1
:: Kill uvicorn process by window title
taskkill /fi "WINDOWTITLE eq Legal Platform - Service" /f >nul 2>&1
echo Service stopped
