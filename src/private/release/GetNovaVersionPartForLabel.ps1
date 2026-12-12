function Get-NovaVersionPartForLabel {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [ValidateSet('Major', 'Minor', 'Patch')]
        [string]$Label = 'Patch'
    )

    if (Test-NovaVersionShouldFinalizePrereleaseTarget -CurrentVersion $CurrentVersion -Label $Label) {
        return Get-NovaVersionPartObject -CurrentVersion $CurrentVersion
    }

    return Get-NovaIncrementedVersionPart -CurrentVersion $CurrentVersion -Label $Label
}

function Get-NovaIncrementedVersionPart {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [Parameter(Mandatory)][string]$Label
    )

    switch ($Label) {
        'Major' {return Get-NovaVersionPart -Major ($CurrentVersion.Major + 1) -Minor 0 -Patch 0}
        'Minor' {return Get-NovaVersionPart -Major $CurrentVersion.Major -Minor ($CurrentVersion.Minor + 1) -Patch 0}
        default {return Get-NovaVersionPart -Major $CurrentVersion.Major -Minor $CurrentVersion.Minor -Patch ($CurrentVersion.Patch + 1)}
    }
}

function Get-NovaVersionPart {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][int]$Major,
        [Parameter(Mandatory)][int]$Minor,
        [Parameter(Mandatory)][int]$Patch
    )

    return [pscustomobject]@{
        Major = $Major
        Minor = $Minor
        Patch = $Patch
    }
}

function Test-NovaVersionShouldFinalizePrereleaseTarget {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [Parameter(Mandatory)][string]$Label
    )

    if ( [string]::IsNullOrWhiteSpace($CurrentVersion.PreReleaseLabel)) {
        return $false
    }

    return (Get-NovaVersionTargetLabelForPrerelease -CurrentVersion $CurrentVersion) -eq $Label
}

function Get-NovaVersionTargetLabelForPrerelease {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion
    )

    if ($CurrentVersion.Patch -gt 0) {
        return 'Patch'
    }

    if ($CurrentVersion.Minor -gt 0) {
        return 'Minor'
    }

    return 'Major'
}

function Get-NovaVersionPartObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion
    )

    return Get-NovaVersionPart -Major $CurrentVersion.Major -Minor $CurrentVersion.Minor -Patch $CurrentVersion.Patch
}
