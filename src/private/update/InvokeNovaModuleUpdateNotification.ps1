function Test-NovaModuleUpdateLookupUnavailable {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][pscustomobject]$LookupResult)

    return $LookupResult.PSObject.Properties.Name -contains 'PmuUnavailable' -and [bool]$LookupResult.PmuUnavailable
}

function Write-NovaModuleUpdateLookupWarning {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$LookupResult, [Parameter(Mandatory)][pscustomobject]$InstalledModule, [Parameter(Mandatory)][bool]$PrereleaseNotificationsEnabled)

    $stableVersion = Get-NovaAvailableSemanticVersion -VersionInfo $LookupResult.Stable
    if (Test-NovaStableUpdateAvailable -StableVersion $stableVersion -InstalledVersion $InstalledModule.SemanticVersion) {
        Write-NovaAvailableModuleUpdateWarning -CurrentVersion $InstalledModule.Version -AvailableVersion $LookupResult.Stable.Version
    }

    if (Test-NovaPrereleaseUpdateAvailable -LookupResult $LookupResult -InstalledVersion $InstalledModule.SemanticVersion -StableVersion $stableVersion -PrereleaseNotificationsEnabled $PrereleaseNotificationsEnabled) {
        Write-NovaAvailableModuleUpdateWarning -CurrentVersion $InstalledModule.Version -AvailableVersion $LookupResult.Prerelease.Version -Prerelease
    }
}

function Write-NovaModuleUpdateLookupUnavailableWarningOutsideCi
{
    [CmdletBinding()]
    param()

    if (-not (Test-NovaContinuousIntegrationEnvironment))
    {
        Write-NovaUpdateLookupUnavailableWarning
    }
}

function Invoke-NovaModuleUpdateNotification {
    [CmdletBinding()]
    param([int]$TimeoutMilliseconds = 6000)

    $preference = Read-NovaUpdateNotificationPreference
    $installedModule = Get-NovaInstalledModuleVersionInfo
    $lookupResult = Invoke-NovaModuleUpdateLookup -AllowPrereleaseNotifications:$preference.PrereleaseNotificationsEnabled -TimeoutMilliseconds $TimeoutMilliseconds
    if ($null -eq $lookupResult) {
        return
    }

    if (Test-NovaModuleUpdateLookupUnavailable -LookupResult $lookupResult) {
        Write-NovaModuleUpdateLookupUnavailableWarningOutsideCi
        return
    }

    Write-NovaModuleUpdateLookupWarning -LookupResult $lookupResult -InstalledModule $installedModule -PrereleaseNotificationsEnabled $preference.PrereleaseNotificationsEnabled
}
