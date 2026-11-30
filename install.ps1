[CmdletBinding()]
param(
    [string]$Profile = 'desktop',
    [string]$Spec = 'github:realcloudblue/dsh-deepseek-status-monitor',
    [string]$DshPath
)

$ErrorActionPreference = 'Stop'

function Find-DshCli {
    if ($DshPath) {
        if (-not (Test-Path -LiteralPath $DshPath)) { throw "dsh.cmd not found at: $DshPath" }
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

    throw 'dsh CLI not found. Install or open DSH Desktop, or add its resources\runtime\cli\bin folder to PATH, then retry.'
}

$dsh = Find-DshCli
Write-Host "Using DSH CLI: $dsh"
Write-Host "Installing $Spec into profile '$Profile' ..."
& $dsh plugin --profile $Profile add $Spec
if ($LASTEXITCODE -ne 0) { throw "Install failed with exit code $LASTEXITCODE" }
Write-Host 'Installed. Restart DSH, then enable the plugin under Settings -> Plugins.'
