function ConvertFrom-NovaCopilotCliArgument {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string[]]$Arguments)

    $Arguments = ConvertTo-NovaCliArgumentArray -BoundParameters $PSBoundParameters -Arguments $Arguments
    $specification = Get-NovaCopilotCliOptionSpecification
    $options = @{}
    for ($index = 0; $index -lt $Arguments.Count; $index++) {
        $option = Resolve-NovaCopilotCliOption -Arguments $Arguments -Index ([ref]$index) -Specification $specification
        $options[$option.Name] = $option.Value
    }

    return $options
}

function Get-NovaCopilotCliOptionSpecification {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        [pscustomobject]@{Pattern = '^(--path|-p)$'; Name = 'Path'; OptionName = '--path'}
        [pscustomobject]@{Pattern = '^(--short-name|-n)$'; Name = 'ShortName'; OptionName = '--short-name'}
        [pscustomobject]@{Pattern = '^(--override-warning|-o)$'; Name = 'OverrideWarning'; OptionName = $null}
        [pscustomobject]@{Pattern = '^(--what-if|-w)$'; Name = 'WhatIf'; OptionName = $null}
        [pscustomobject]@{Pattern = '^(--verbose|-v)$'; Name = 'Verbose'; OptionName = $null}
    )
}

function Resolve-NovaCopilotCliOption {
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
