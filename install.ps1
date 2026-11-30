[CmdletBinding()]
param(
    [string]$Profile = 'desktop',
    [string]$Spec = 'github:realcloudblue/dsh-deepseek-status-monitor',
    [string]$DshPath
)

$ErrorActionPreference = 'Stop'

function Find-DshCli {
    if ($DshPath) {
        if (-not (Test-Path -LiteralPath $DshPath)) { throw "指定的 dsh 路径不存在：$DshPath" }
        return (Resolve-Path -LiteralPath $DshPath).Path
    }

    $command = Get-Command dsh -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($command) { return $command.Source }

    $candidates = [System.Collections.Generic.List[string]]::new()
    $roots = @(
        $env:ProgramFiles,
        ${env:ProgramFiles(x86)},
        $(if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Programs' })
    )
    foreach ($root in $roots) {
        if ([string]::IsNullOrWhiteSpace($root)) { continue }
        $candidates.Add((Join-Path $root 'DSH\resources\runtime\cli\bin\dsh.cmd'))
    }

    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($key in $uninstallKeys) {
        foreach ($item in @(Get-ItemProperty $key -ErrorAction SilentlyContinue)) {
            if ($item.DisplayName -like '*DeepSeek Harness*' -and $item.InstallLocation) {
                $candidates.Add((Join-Path $item.InstallLocation 'resources\runtime\cli\bin\dsh.cmd'))
            }
        }
    }

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }

    throw '找不到 dsh CLI。请先安装或打开 DSH 桌面端，或把 DSH 的 resources\runtime\cli\bin 加入 PATH 后重试。'
}

$dsh = Find-DshCli
Write-Host "使用 DSH CLI: $dsh"
Write-Host "安装 $Spec 到 profile '$Profile' ..."
& $dsh plugin --profile $Profile add $Spec
if ($LASTEXITCODE -ne 0) { throw "安装失败，退出码 $LASTEXITCODE" }
Write-Host '安装完成。重启 DSH 后到 Settings → Plugins 启用插件。'
