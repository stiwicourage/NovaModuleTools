function Invoke-NovaCliInstallWorkflow {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $installedPath = Copy-NovaCliLauncher -SourcePath $WorkflowContext.SourcePath -TargetPath $WorkflowContext.TargetPath -Force:$WorkflowContext.Force
    $directoryOnPath = Test-NovaCliDirectoryOnPath -Directory $WorkflowContext.TargetDirectory
    Write-NovaCliInstallPathWarning -Directory $WorkflowContext.TargetDirectory -DirectoryOnPath $directoryOnPath
    $result = Get-NovaCliInstallResult -InstalledPath $installedPath -Directory $WorkflowContext.TargetDirectory -DirectoryOnPath $directoryOnPath

    Write-NovaCliInstallResult -Result $result
    return $result
}

function Write-NovaCliInstallPathWarning {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Directory, [Parameter(Mandatory)][bool]$DirectoryOnPath)

    if (-not $DirectoryOnPath) {
        Write-Warning "Installed nova to $Directory, but that directory is not currently in PATH. Add it to your shell profile, start a new shell, and then run 'nova --help'."
    }
}

function Get-NovaCliInstallResult {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([Parameter(Mandatory)][string]$InstalledPath, [Parameter(Mandatory)][string]$Directory, [Parameter(Mandatory)][bool]$DirectoryOnPath)

    return [pscustomobject]@{
        CommandName = 'nova'
        InstalledPath = $InstalledPath
        DestinationDirectory = $Directory
        DirectoryOnPath = $DirectoryOnPath
        ReleaseNotesUri = Get-NovaModuleReleaseNotesUri
    }
}

function Write-NovaCliInstallResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    Write-Host "Installed nova launcher: $( $Result.InstalledPath )"

    foreach ($line in (Get-NovaCliInstallNextStepLine -Result $Result)) {
        Write-Host $line
    }
}

function Get-NovaCliInstallNextStepLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$Result)

    $pathStep = @("Add $( $Result.DestinationDirectory ) to your PATH", 'Start a new shell')
    return $Result.DirectoryOnPath ? @('Next step:', 'nova --help') : (@('Next steps:') + $pathStep + @('nova --help'))
}
