function Get-NovaSupportedPesterModuleSpecification {
    [CmdletBinding()]
    param(
        [AllowNull()][pscustomobject]$ProjectInfo
    )

    $moduleRequirement = Get-NovaPesterModuleRequirement -ProjectInfo $ProjectInfo
    $selectedVersion = [version](@(Get-NovaPesterModuleCandidate -ModuleRequirement $moduleRequirement))[0].Version

    return [pscustomobject]@{
        Name = 'Pester'
        MinimumVersion = $moduleRequirement.MinimumVersion
        MaximumVersion = $moduleRequirement.MaximumVersion
        SelectedVersion = $selectedVersion
        FullyQualifiedName = Get-NovaPesterFullyQualifiedName -Version $selectedVersion
    }
}

function Get-NovaPesterFullyQualifiedName {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][version]$Version
    )

    return @{
        ModuleName = 'Pester'
        RequiredVersion = [string]$Version
    }
}

function Get-NovaPesterModuleCandidate {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ModuleRequirement
    )

    foreach ($listAvailable in $false, $true) {
        $candidate = @(Select-NovaSupportedPesterModule -ListAvailable:$listAvailable -ModuleRequirement $ModuleRequirement)
        if ($candidate.Count -gt 0) {
            return $candidate
        }
    }

    Stop-NovaOperation -Message (Get-NovaPesterDependencyMessage -ModuleRequirement $ModuleRequirement) -ErrorId 'Nova.Dependency.PesterDependencyMissing' -Category ResourceUnavailable -TargetObject 'Pester'
}

function Select-NovaSupportedPesterModule {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [switch]$ListAvailable,
        [Parameter(Mandatory)][pscustomobject]$ModuleRequirement
    )

    return @(
    Get-Module -Name Pester -ListAvailable:$ListAvailable |
            Where-Object {Test-NovaPesterModuleVersionSupported -Version $_.Version -ModuleRequirement $ModuleRequirement} |
            Sort-Object Version -Descending
    )
}

function Test-NovaPesterModuleVersionSupported {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [AllowNull()][object]$Version,
        [Parameter(Mandatory)][pscustomobject]$ModuleRequirement
    )

    if ($null -eq $Version) {
        return $false
    }

    $resolvedVersion = [version]$Version
    return $resolvedVersion -ge $ModuleRequirement.MinimumVersion -and $resolvedVersion -le $ModuleRequirement.MaximumVersion
}

function Get-NovaPesterDependencyMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ModuleRequirement
    )

    $supportedVersionText = Get-NovaPesterVersionRangeText -ModuleRequirement $ModuleRequirement
    $installedVersion = @(Get-NovaInstalledPesterVersionText)
    if ($installedVersion.Count -eq 0) {
        return "The module Pester must be installed to run Nova tests. Install a supported Pester version from $supportedVersionText and try again."
    }

    return "Nova tests require Pester from $supportedVersionText. Installed versions: $( $installedVersion -join ', ' ). Install a supported Pester 5.x version and try again."
}

function Get-NovaInstalledPesterVersionText {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
    Get-Module -Name Pester -ListAvailable |
            Sort-Object Version -Descending |
            ForEach-Object {[string]$_.Version} |
            Select-Object -Unique
    )
}
