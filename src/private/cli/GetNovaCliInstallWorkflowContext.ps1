function Get-NovaCliInstallWorkflowContext {
    [CmdletBinding()]
    param([string]$DestinationDirectory, [switch]$Force)

    Assert-NovaCliInstallPlatformSupported
    $targetDirectory = Get-NovaCliInstallDirectory -DestinationDirectory $DestinationDirectory
    $targetPath = Join-Path $targetDirectory 'nova'
    Assert-NovaCliInstallTargetAvailable -TargetPath $targetPath -Force:$Force

    return [pscustomobject]@{
        SourcePath = Get-NovaCliLauncherPath
        TargetPath = $targetPath
        TargetDirectory = $targetDirectory
        Force = $Force.IsPresent
        Action = 'Install nova CLI launcher'
    }
}

function Assert-NovaCliInstallTargetAvailable {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$TargetPath, [switch]$Force)

    if ((Test-Path -LiteralPath $TargetPath) -and -not $Force) {
        Stop-NovaOperation -Message "Target file already exists: $TargetPath. Use -Force to overwrite it." -ErrorId 'Nova.Workflow.CliInstallTargetExists' -Category ResourceExists -TargetObject $TargetPath
    }
}

function Assert-NovaCliInstallPlatformSupported {
    [CmdletBinding()]
    param()

    if ($IsWindows) {
        Stop-NovaOperation -Message 'Install-NovaCli currently supports macOS/Linux only. On Windows, use the nova alias inside pwsh after importing NovaModuleTools.' -ErrorId 'Nova.Environment.UnsupportedCliInstallPlatform' -Category NotImplemented -TargetObject 'Windows'
    }
}
