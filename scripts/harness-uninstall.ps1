# harness-uninstall Windows 启动器（PowerShell）
# 自动查找 Git Bash 或 WSL 来运行对应的 .sh 脚本

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scriptBase = [System.IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Name)
$scriptPath = "$scriptDir/$scriptBase.sh"

# 1) 尝试 Git Bash（Git for Windows 自带）
if (Get-Command bash -ErrorAction SilentlyContinue) {
    & bash $scriptPath @args
    exit $LASTEXITCODE
}

# 2) 尝试 WSL（自动转换 Windows 路径 → WSL 路径）
if (Get-Command wsl -ErrorAction SilentlyContinue) {
    # 尝试用 wslpath 转换路径（处理 C:\... → /mnt/c/...）
    $wslScript = $null
    try {
        $wslScript = (& wsl wslpath $scriptPath 2>$null) -replace "`r`n|`n|`r", ""
    } catch { }
    if ($wslScript) {
        & wsl bash $wslScript @args
    } else {
        & wsl bash $scriptPath @args
    }
    exit $LASTEXITCODE
}

# 3) 都不行
Write-Host "[harness-uninstall] 未找到 bash 环境。请安装以下任一工具：" -ForegroundColor Red
Write-Host "  - Git for Windows: https://git-scm.com （推荐，安装即用）"
Write-Host "  - WSL: 在 PowerShell 管理员模式下运行 wsl --install"
exit 1