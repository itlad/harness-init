$d = Split-Path -Parent $MyInvocation.MyCommand.Path
$n = [IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Name)
if (Get-Command bash -ea 0) { & bash "$d/$n.sh" @args; exit $LASTEXITCODE }
if (Get-Command wsl  -ea 0) { & wsl bash "$d/$n.sh" @args; exit $LASTEXITCODE }
Write-Error "[harness-init] 未找到 bash。请安装 Git for Windows 或启用 WSL。"; exit 1