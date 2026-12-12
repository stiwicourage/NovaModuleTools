function Get-NovaModuleUpdateWarningInstructionLine {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([switch]$Prerelease)

    $updateLineList = @('', 'Update:', 'PS> Update-NovaModuleTool', '% nova update')
    $prereleaseLineList = @(
        ''
        'To stop prerelease update notifications:'
        'PS> Set-NovaUpdateNotificationPreference -DisablePrereleaseNotifications'
        '% nova notification --disable'
        'Stable release notifications remain enabled.'
    )

    return $Prerelease ? ($updateLineList + $prereleaseLineList) : $updateLineList
}

function Write-NovaAvailableModuleUpdateWarning {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$CurrentVersion, [Parameter(Mandatory)][string]$AvailableVersion, [switch]$Prerelease)

    $moduleName = 'NovaModuleTools'
    $releaseNotesUri = Get-NovaModuleReleaseNotesUri
    $heading = $Prerelease ? "A newer $moduleName prerelease is available." : "A newer $moduleName release is available."
    $releaseNotesLine = @(if ($null -ne $releaseNotesUri) {"Release notes: $releaseNotesUri"})
    $messageLines = @($heading, "Current: $CurrentVersion", "Available: $AvailableVersion") + $releaseNotesLine
    $messageLines += Get-NovaModuleUpdateWarningInstructionLine -Prerelease:$Prerelease

    Write-Warning ($messageLines -join [Environment]::NewLine)
}
