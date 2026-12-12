function Get-NovaCliLauncherPath {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $commandRoot = Get-NovaCliInstallCommandRoot
    $candidateList = @((Join-Path $commandRoot 'resources/nova'), (Join-Path $commandRoot '../resources/nova'))
    $existing = $candidateList | ForEach-Object {[System.IO.Path]::GetFullPath($_)} | Where-Object -FilterScript {Test-Path -LiteralPath $_} | Select-Object -First 1
    if ($null -ne $existing) {
        return $existing
    }

    Stop-NovaOperation -Message "Nova CLI launcher not found. Checked: $( ($candidateList | ForEach-Object {[System.IO.Path]::GetFullPath($_)}) -join ', ' )" -ErrorId 'Nova.Environment.CliLauncherNotFound' -Category ObjectNotFound -TargetObject 'nova'
}

function Get-NovaCliInstallCommandRoot {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $command = Get-Command -Name 'Install-NovaCli' -CommandType Function -ErrorAction SilentlyContinue
    if ($null -eq $command) {
        Stop-NovaOperation -Message 'Install-NovaCli command not found.' -ErrorId 'Nova.Environment.CliInstallCommandNotFound' -Category ObjectNotFound -TargetObject 'Install-NovaCli'
    }

    $commandFile = $command.ScriptBlock.File
    if ( [string]::IsNullOrWhiteSpace($commandFile)) {
        Stop-NovaOperation -Message 'Install-NovaCli must be loaded from a file-backed module.' -ErrorId 'Nova.Environment.CliInstallCommandNotFileBacked' -Category ResourceUnavailable -TargetObject 'Install-NovaCli'
    }

    return Split-Path -Parent $commandFile
}
