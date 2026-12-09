function Invoke-NovaModuleUpdateNotification {
    [CmdletBinding()]
    param(
        [int]$TimeoutMilliseconds = 6000
    )

    $preference = Read-NovaUpdateNotificationPreference
    $installedModule = Get-NovaInstalledModuleVersionInfo
    $lookupResult = Invoke-NovaModuleUpdateLookup -AllowPrereleaseNotifications:$preference.PrereleaseNotificationsEnabled -TimeoutMilliseconds $TimeoutMilliseconds
    if ($null -eq $lookupResult) {
        return
    }

    if ($lookupResult.PSObject.Properties.Name -contains 'PmuUnavailable' -and $lookupResult.PmuUnavailable)
    {
        Write-NovaUpdateLookupUnavailableWarning
        return
    }

    $stableVersion = Get-NovaAvailableSemanticVersion -VersionInfo $lookupResult.Stable

    if (Test-NovaStableUpdateAvailable -StableVersion $stableVersion -InstalledVersion $installedModule.SemanticVersion) {
        Write-NovaAvailableModuleUpdateWarning -CurrentVersion $installedModule.Version -AvailableVersion $lookupResult.Stable.Version
    }

    if (-not (Test-NovaPrereleaseUpdateAvailable -LookupResult $lookupResult -InstalledVersion $installedModule.SemanticVersion -StableVersion $stableVersion -PrereleaseNotificationsEnabled $preference.PrereleaseNotificationsEnabled)) {
        return
    }

    Write-NovaAvailableModuleUpdateWarning -CurrentVersion $installedModule.Version -AvailableVersion $lookupResult.Prerelease.Version -Prerelease
}

