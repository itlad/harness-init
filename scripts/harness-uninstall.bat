@echo off
setlocal

:: harness-uninstall Windows 启动器
:: 自动查找 Git Bash 或 WSL 来运行对应的 .sh 脚本

set "SCRIPT_DIR=%~dp0"
set "SCRIPT_NAME=%~n0"

:: 1) 尝试 Git Bash（Git for Windows 自带）
where bash >nul 2>&1
if %ERRORLEVEL% equ 0 (
    bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %*
    exit /b %ERRORLEVEL%
)

:: 2) 尝试 WSL（自动转换 Windows 路径为 WSL 路径）
where wsl >nul 2>&1
if %ERRORLEVEL% equ 0 (
    for /f "delims=" %%i in ('wsl wslpath "%SCRIPT_DIR%%SCRIPT_NAME%.sh" 2^>nul') do set "WSL_SCRIPT=%%i"
    if defined WSL_SCRIPT (
        wsl bash "%WSL_SCRIPT%" %*
    ) else (
        wsl bash "%SCRIPT_DIR%%SCRIPT_NAME%.sh" %*
    )
    exit /b %ERRORLEVEL%
)

:: 3) 都不行
echo [harness-uninstall] 未找到 bash 环境。请安装以下任一工具：
echo   - Git for Windows: https://git-scm.com （推荐，安装即用）
echo   - WSL: 在 PowerShell 管理员模式下运行 wsl --install
exit /b 1