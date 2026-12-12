function Test-NovaPrereleaseUpdateAvailable {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][pscustomobject]$LookupResult, [Parameter(Mandatory)][semver]$InstalledVersion, [semver]$StableVersion, [Parameter(Mandatory)][bool]$PrereleaseNotificationsEnabled)

    if (-not $PrereleaseNotificationsEnabled -or $null -eq $LookupResult.Prerelease) {
        return $false
    }

    $isNewer = [semver]$LookupResult.Prerelease.Version -gt $InstalledVersion
    return $isNewer -and ($null -eq $StableVersion -or $LookupResult.Prerelease.Version -ne $LookupResult.Stable.Version)
}
