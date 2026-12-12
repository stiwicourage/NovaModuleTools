function Get-NovaPesterModuleRequirement {
    [CmdletBinding()]
    param(
        [AllowNull()][pscustomobject]$ProjectInfo
    )

    $supportedRequirement = Get-NovaSupportedPesterRange
    $pesterModule = Get-NovaManifestPesterModule -ProjectInfo $ProjectInfo
    if ($null -ne $pesterModule) {
        $manifestRequirement = Get-NovaManifestPesterRequirement -PesterModule $pesterModule
        Assert-NovaPesterModuleRequirementSupported -ModuleRequirement $manifestRequirement -SupportedRequirement $supportedRequirement
    }

    return $supportedRequirement
}

function Get-NovaSupportedPesterRange {
    [CmdletBinding()]
    param()

    return [pscustomobject]@{
        Name = 'Pester'
        MinimumVersion = [version]'5.7.1'
        MaximumVersion = [version]'5.10.0'
    }
}

function Get-NovaManifestPesterModule {
    [CmdletBinding()]
    param(
        [AllowNull()][pscustomobject]$ProjectInfo
    )

    $manifestSettings = Get-NovaPesterSettingValue -InputObject $ProjectInfo -Name 'Manifest'
    $requiredModules = @(Get-NovaPesterSettingValue -InputObject $manifestSettings -Name 'RequiredModules')

    return $requiredModules |
            Where-Object {(Get-NovaPesterSettingValue -InputObject $_ -Name 'ModuleName') -eq 'Pester'} |
            Select-Object -First 1
}

function Get-NovaManifestPesterRequirement {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$PesterModule
    )

    return [pscustomobject]@{
        Name = 'Pester'
        MinimumVersion = [version](Get-NovaPesterVersionText -InputObject $PesterModule -Name 'ModuleVersion' -DefaultValue '5.7.1')
        MaximumVersion = [version](Get-NovaPesterVersionText -InputObject $PesterModule -Name 'MaximumVersion' -DefaultValue '5.10.0')
    }
}

function Assert-NovaPesterModuleRequirementSupported {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ModuleRequirement,
        [Parameter(Mandatory)][pscustomobject]$SupportedRequirement
    )

    if ($ModuleRequirement.MinimumVersion -eq $SupportedRequirement.MinimumVersion -and $ModuleRequirement.MaximumVersion -eq $SupportedRequirement.MaximumVersion) {
        return
    }

    $supportedVersionText = Get-NovaPesterVersionRangeText -ModuleRequirement $SupportedRequirement
    $declaredVersionText = Get-NovaPesterVersionRangeText -ModuleRequirement $ModuleRequirement
    Stop-NovaOperation -Message "Nova tests support Pester only from $supportedVersionText. project.json declares Pester from $declaredVersionText. Update project.json to match Nova's supported range and try again." -ErrorId 'Nova.Dependency.UnsupportedPesterVersionRequirement' -Category InvalidData -TargetObject 'project.json'
}

function Get-NovaPesterVersionText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][object]$InputObject,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$DefaultValue
    )

    $value = [string](Get-NovaPesterSettingValue -InputObject $InputObject -Name $Name)
    if ( [string]::IsNullOrWhiteSpace($value)) {
        return $DefaultValue
    }

    return $value
}
