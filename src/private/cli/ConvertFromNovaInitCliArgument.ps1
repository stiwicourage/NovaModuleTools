function ConvertFrom-NovaInitCliArgument {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([string[]]$Arguments)

    $Arguments = ConvertTo-NovaCliArgumentArray -BoundParameters $PSBoundParameters -Arguments $Arguments
    $options = @{}
    for ($index = 0; $index -lt $Arguments.Count; $index++) {
        $option = Resolve-NovaInitCliOption -Arguments $Arguments -Index ([ref]$index)
        $options[$option.Name] = $option.Value
    }

    return $options
}

function Resolve-NovaInitCliOption {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([string[]]$Arguments, [Parameter(Mandatory)][ref]$Index)

    $token = $Arguments[$Index.Value]
    if ($token -match '^(--path|-p)$') {
        return [pscustomobject]@{Name = 'Path'; Value = Get-NovaCliRequiredArgumentValue -Arguments $Arguments -Index $Index -OptionName '--path'}
    }

    if ($token -notmatch '^(--example|-e)$') {
        Invoke-NovaCliInitUnsupportedArgumentError -Token $token
    }

    return [pscustomobject]@{Name = 'Example'; Value = $true}
}

function Invoke-NovaCliInitUnsupportedArgumentError {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Token)

    if ($Token.StartsWith('-')) {
        Stop-NovaOperation -Message "Unknown argument: $Token" -ErrorId 'Nova.Validation.UnknownCliArgument' -Category InvalidArgument -TargetObject $Token
    }

    Stop-NovaOperation -Message "Unsupported 'nova init' usage: positional paths are no longer accepted. Use 'nova init --path $Token' or 'nova init -p $Token' instead." -ErrorId 'Nova.Validation.UnsupportedInitCliUsage' -Category InvalidArgument -TargetObject $Token
}
