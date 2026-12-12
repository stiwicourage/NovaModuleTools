function Add-NovaCliDeliveryOption {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Options,
        [Parameter(Mandatory)][string[]]$AllowedOptionNameList,
        [Parameter(Mandatory)][pscustomobject]$Option,
        [Parameter(Mandatory)][string]$Token
    )

    if ($Option.Name -notin $AllowedOptionNameList) {
        Stop-NovaOperation -Message "Unknown argument: $Token" -ErrorId 'Nova.Validation.UnknownCliArgument' -Category InvalidArgument -TargetObject $token
    }

    $Options[$Option.Name] = $Option.Value
}

function ConvertFrom-NovaCliArgument {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string[]]$Arguments, [string[]]$AllowedOptionNameList)

    $Arguments = ConvertTo-NovaCliArgumentArray -BoundParameters $PSBoundParameters -Arguments $Arguments
    $allowedName = Get-NovaCliDeliveryAllowedOptionName -AllowedOptionNameList $AllowedOptionNameList
    $specification = Get-NovaCliDeliveryOptionSpecification
    $options = @{}
    for ($index = 0; $index -lt $Arguments.Count; $index++) {
        $token = $Arguments[$index]
        $option = Resolve-NovaCliDeliveryOption -Arguments $Arguments -Index ([ref]$index) -Specification $specification
        Add-NovaCliDeliveryOption -Options $options -AllowedOptionNameList $allowedName -Option $option -Token $token
    }

    return $options
}

function Get-NovaCliDeliveryAllowedOptionName {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([string[]]$AllowedOptionNameList)

    return $null -eq $AllowedOptionNameList ? @('Local', 'Repository', 'ModuleDirectoryPath', 'ApiKey', 'SkipTests', 'ContinuousIntegration', 'OverrideWarning') : $AllowedOptionNameList
}

function Get-NovaCliDeliveryOptionSpecification {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        [pscustomobject]@{Pattern = '^(--local|-l)$'; Name = 'Local'; OptionName = $null}
        [pscustomobject]@{Pattern = '^(--repository|-r)$'; Name = 'Repository'; OptionName = '--repository'}
        [pscustomobject]@{Pattern = '^(--path|-p)$'; Name = 'ModuleDirectoryPath'; OptionName = '--path'}
        [pscustomobject]@{Pattern = '^(--api-key|-k)$'; Name = 'ApiKey'; OptionName = '--api-key'}
        [pscustomobject]@{Pattern = '^(--skip-tests|-s)$'; Name = 'SkipTests'; OptionName = $null}
        [pscustomobject]@{Pattern = '^(--continuous-integration|-i)$'; Name = 'ContinuousIntegration'; OptionName = $null}
        [pscustomobject]@{Pattern = '^(--override-warning|-o)$'; Name = 'OverrideWarning'; OptionName = $null}
    )
}

function Resolve-NovaCliDeliveryOption {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([string[]]$Arguments, [Parameter(Mandatory)][ref]$Index, [Parameter(Mandatory)][object[]]$Specification)

    $token = $Arguments[$Index.Value]
    $match = $Specification | Where-Object -FilterScript {$token -match $_.Pattern} | Select-Object -First 1
    if ($null -eq $match) {
        Stop-NovaOperation -Message "Unknown argument: $token" -ErrorId 'Nova.Validation.UnknownCliArgument' -Category InvalidArgument -TargetObject $token
    }

    $value = $null -eq $match.OptionName ? $true : (Get-NovaCliRequiredArgumentValue -Arguments $Arguments -Index $Index -OptionName $match.OptionName)

    return [pscustomobject]@{Name = $match.Name; Value = $value}
}

function ConvertFrom-NovaPackageCliArgument {
    [CmdletBinding()]
    param(
        [string[]]$Arguments
    )

    return ConvertFrom-NovaCliArgument -Arguments $Arguments -AllowedOptionNameList @('SkipTests', 'OverrideWarning')
}
