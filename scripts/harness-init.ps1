# harness-init Windows 启动器（PowerShell）
# 自动查找 Git Bash 或 WSL 来运行对应的 .sh 脚本

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scriptBase = [System.IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Name)

# 1) 尝试 Git Bash（Git for Windows 自带）
if (Get-Command bash -ErrorAction SilentlyContinue) {
    & bash "$scriptDir/$scriptBase.sh" @args
    exit $LASTEXITCODE
}

# 2) 尝试 WSL
if (Get-Command wsl -ErrorAction SilentlyContinue) {
    & wsl bash "$scriptDir/$scriptBase.sh" @args
    exit $LASTEXITCODE
}

# 3) 都不行
Write-Host "[harness-init] 未找到 bash 环境。请安装以下任一工具：" -ForegroundColor Red
Write-Host "  - Git for Windows: https://git-scm.com （推荐，安装即用）"
Write-Host "  - WSL: 在 PowerShell 管理员模式下运行 wsl --install"
exit 1