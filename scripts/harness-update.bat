@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
set "SCRIPT_NAME=%~n0"
where bash >nul 2>&1 && (bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %* & exit /b %ERRORLEVEL%)
where wsl  >nul 2>&1 && (wsl bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %* & exit /b %ERRORLEVEL%)
echo [harness-init] 未找到 bash 环境。请安装 Git for Windows（https://git-scm.com）或启用 WSL。
exit /b 1