function Get-NovaVersionUpdatePlan {
    [CmdletBinding()]
    param(
        [ValidateSet('Major', 'Minor', 'Patch')]
        [string]$Label = 'Patch',
        [switch]$PreviewRelease,
        [switch]$StableRelease,
        [pscustomobject]$ProjectInfo
    )

    $projectInfo = Get-NovaVersionUpdateProjectInfo -ProjectInfo $ProjectInfo
    return Get-NovaVersionUpdatePlanObject -ProjectInfo $projectInfo -Label $Label -PreviewRelease:$PreviewRelease -StableRelease:$StableRelease
}

function Get-NovaVersionUpdatePlanObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][string]$Label,
        [switch]$PreviewRelease,
        [switch]$StableRelease
    )

    $currentVersion = Get-NovaCurrentVersionForUpdatePlan -ProjectInfo $ProjectInfo
    return [pscustomobject]@{
        ProjectFile = $ProjectInfo.ProjectJSON
        CurrentVersion = $currentVersion
        NewVersion = Get-NovaNewVersionForUpdatePlan -CurrentVersion $currentVersion -Label $Label -PreviewRelease:$PreviewRelease -StableRelease:$StableRelease
    }
}

function Get-NovaNewVersionForUpdatePlan {
    [CmdletBinding()]
    [OutputType([semver])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [Parameter(Mandatory)][string]$Label,
        [switch]$PreviewRelease,
        [switch]$StableRelease
    )

    $versionPart = Get-NovaVersionPartForUpdatePlan -CurrentVersion $CurrentVersion -Label $Label -PreviewRelease:$PreviewRelease
    $releaseType = Get-NovaVersionPreReleaseLabel -CurrentVersion $CurrentVersion -PreviewRelease:$PreviewRelease -StableRelease:$StableRelease
    return [semver]::new($versionPart.Major, $versionPart.Minor, $versionPart.Patch, $releaseType, $null)
}

function Get-NovaVersionUpdateProjectInfo {
    [CmdletBinding()]
    param(
        [pscustomobject]$ProjectInfo
    )

    if ($null -ne $ProjectInfo) {
        return $ProjectInfo
    }

    return Get-NovaProjectInfo
}

function Get-NovaCurrentVersionForUpdatePlan {
    [CmdletBinding()]
    [OutputType([semver])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    $hasVersion = $ProjectInfo.PSObject.Properties.Name -contains 'Version'
    if ($hasVersion -and -not [string]::IsNullOrWhiteSpace($ProjectInfo.Version)) {
        return [semver]$ProjectInfo.Version
    }

    $projectJsonData = Read-ProjectJsonData -ProjectJsonPath $ProjectInfo.ProjectJSON
    return [semver]$projectJsonData.Version
}

function Get-NovaVersionPartForUpdatePlan {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [Parameter(Mandatory)][string]$Label,
        [switch]$PreviewRelease
    )

    if (Test-NovaVersionShouldPreserveInitialStableReleaseTarget -CurrentVersion $CurrentVersion -PreviewRelease:$PreviewRelease) {
        return Get-NovaVersionPartObject -CurrentVersion $CurrentVersion
    }

    if ($PreviewRelease) {
        return Get-NovaPreviewVersionPartForUpdatePlan -CurrentVersion $CurrentVersion
    }

    return Get-NovaVersionPartForLabel -CurrentVersion $CurrentVersion -Label $Label
}

function Get-NovaPreviewVersionPartForUpdatePlan {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion
    )

    if (-not [string]::IsNullOrWhiteSpace($CurrentVersion.PreReleaseLabel)) {
        return Get-NovaVersionPartObject -CurrentVersion $CurrentVersion
    }

    return Get-NovaVersionPartForLabel -CurrentVersion $CurrentVersion -Label Patch
}

function Test-NovaVersionShouldPreserveInitialStableReleaseTarget {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [switch]$PreviewRelease
    )

    if ($PreviewRelease -or -not [string]::IsNullOrWhiteSpace($CurrentVersion.PreReleaseLabel)) {
        return $false
    }

    return Test-NovaVersionIsInitialStableRelease -CurrentVersion $CurrentVersion
}

function Test-NovaVersionIsInitialStableRelease {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion
    )

    return $CurrentVersion.Major -eq 1 -and $CurrentVersion.Minor -eq 0 -and $CurrentVersion.Patch -eq 0
}
