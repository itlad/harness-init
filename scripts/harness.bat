@echo off
setlocal
:: harness Windows 启动器
set "SCRIPT_DIR=%~dp0"
where bash >nul 2>&1 && (bash "%SCRIPT_DIR%harness.sh" %* & exit /b %ERRORLEVEL%)
where wsl  >nul 2>&1 && (
    for /f "delims=" %%i in ('wsl wslpath "%SCRIPT_DIR%harness.sh" 2^>nul') do set "WSL_SCRIPT=%%i"
    if defined WSL_SCRIPT (wsl bash "%WSL_SCRIPT%" %*) else (wsl bash "%SCRIPT_DIR%harness.sh" %*)
    exit /b %ERRORLEVEL%
)
echo [harness] 未找到 bash 环境。请安装 Git for Windows（https://git-scm.com）或启用 WSL。
exit /b 1
