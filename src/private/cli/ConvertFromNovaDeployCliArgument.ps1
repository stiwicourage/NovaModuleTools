function ConvertFrom-NovaDeployCliArgument {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string[]]$Arguments)

    $Arguments = ConvertTo-NovaCliArgumentArray -BoundParameters $PSBoundParameters -Arguments $Arguments
    $specification = Get-NovaDeployCliOptionSpecification
    $options = @{}
    for ($index = 0; $index -lt $Arguments.Count; $index++) {
        $option = Resolve-NovaDeployCliOption -Arguments $Arguments -Index ([ref]$index) -Specification $specification
        Add-NovaDeployCliOptionValue -Options $options -Option $option
    }

    return $options
}

function Get-NovaDeployCliOptionSpecification {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        [pscustomobject]@{Pattern = '^(--repository|-r)$'; Name = 'Repository'; Kind = 'Single'}
        [pscustomobject]@{Pattern = '^(--url|-u)$'; Name = 'Url'; Kind = 'Single'}
        [pscustomobject]@{Pattern = '^(--upload-path|-o)$'; Name = 'UploadPath'; Kind = 'Single'}
        [pscustomobject]@{Pattern = '^(--token|-k)$'; Name = 'Token'; Kind = 'Single'}
    ) + (Get-NovaDeployCliExtraOptionSpecification)
}

function Get-NovaDeployCliExtraOptionSpecification {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        [pscustomobject]@{Pattern = '^(--path|-p)$'; Name = 'PackagePath'; Kind = 'Multiple'}
        [pscustomobject]@{Pattern = '^(--type|-t)$'; Name = 'PackageType'; Kind = 'Multiple'}
        [pscustomobject]@{Pattern = '^(--token-env|-e)$'; Name = 'TokenEnvironmentVariable'; Kind = 'Single'}
        [pscustomobject]@{Pattern = '^(--auth-scheme|-a)$'; Name = 'AuthenticationScheme'; Kind = 'Single'}
        [pscustomobject]@{Pattern = '^(--header|-H)$'; Name = 'Header'; Kind = 'Header'}
    )
}

function Resolve-NovaDeployCliOption {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([string[]]$Arguments, [Parameter(Mandatory)][ref]$Index, [Parameter(Mandatory)][object[]]$Specification)

    $token = $Arguments[$Index.Value]
    $match = $Specification | Where-Object -FilterScript {$token -match $_.Pattern} | Select-Object -First 1
    if ($null -eq $match) {
        Stop-NovaOperation -Message "Unknown argument: $token" -ErrorId 'Nova.Validation.UnknownCliArgument' -Category InvalidArgument -TargetObject $token
    }

    $value = Get-NovaCliRequiredArgumentValue -Arguments $Arguments -Index $Index -OptionName ([regex]::Match($match.Pattern, '--[a-z-]+').Value)
    return [pscustomobject]@{Name = $match.Name; Kind = $match.Kind; Value = $value}
}

function Add-NovaDeployCliOptionValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Options, [Parameter(Mandatory)][pscustomobject]$Option)

    switch ($Option.Kind) {
        'Header' {Add-NovaCliHeaderOption -Options $Options -HeaderArgument $Option.Value}
        'Multiple' {Add-NovaCliOptionValue -Options $Options -Name $Option.Name -Value $Option.Value}
        default {$Options[$Option.Name] = $Option.Value}
    }
}
