# harness Windows 启动器（PowerShell）
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scriptPath = "$scriptDir/harness.sh"
if (Get-Command bash -ea 0) { & bash $scriptPath @args; exit $LASTEXITCODE }
if (Get-Command wsl  -ea 0) {
    try { $wp = (& wsl wslpath $scriptPath 2>$null) -replace "`r`n|`n|`r","" } catch { $wp = $null }
    if ($wp) { & wsl bash $wp @args } else { & wsl bash $scriptPath @args }
    exit $LASTEXITCODE
}
Write-Error "[harness] 未找到 bash。请安装 Git for Windows 或启用 WSL。"; exit 1
