function Get-NovaPackageMetadataList {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Package metadata list is the domain term represented by this helper.')]
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $packageTypeList = @(Get-NovaConfiguredPackageTypeList -PackageSettings $ProjectInfo.Package)
    $includeLatest = Test-NovaPackageLatestEnabled -PackageSettings $ProjectInfo.Package -Version $ProjectInfo.Version

    return @(foreach ($packageType in $packageTypeList) {
        Get-NovaPackageMetadata -ProjectInfo $ProjectInfo -PackageType $packageType
        if ($includeLatest) {Get-NovaPackageMetadata -ProjectInfo $ProjectInfo -PackageType $packageType -Latest}
    })
}

function Get-NovaConfiguredPackageTypeList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowNull()]$PackageSettings)

    $configuredPackageTypes = $PackageSettings -is [System.Collections.IDictionary] ? @($PackageSettings['Types']) : @($PackageSettings.Types)
    $packageTypeList = @($configuredPackageTypes | Where-Object {$_})
    return $packageTypeList.Count -gt 0 ? $packageTypeList : @('NuGet')
}

function Test-NovaPackageLatestEnabled {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()]$PackageSettings, [Parameter(Mandatory)][string]$Version)

    $latestPolicy = Get-NovaPackageLatestPolicy -PackageSettings $PackageSettings
    if ($latestPolicy -eq 'stable') {
        return Test-NovaPackageVersionIsStable -Version $Version
    }

    return $latestPolicy -eq 'always'
}

function Get-NovaPackageLatestPolicy {
    [CmdletBinding()]
    param(
        [AllowNull()]$PackageSettings
    )

    return ConvertTo-NovaPackageLatestPolicy -Value (Get-NovaPackageSettingValue -InputObject $PackageSettings -Name 'Latest')
}

function Test-NovaPackageVersionIsStable {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$Version
    )

    return [string]::IsNullOrWhiteSpace(([semver]$Version).PreReleaseLabel)
}
