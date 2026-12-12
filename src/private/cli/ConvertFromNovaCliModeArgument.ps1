function Get-NovaCliModeArgumentValue {
    [CmdletBinding()]
    param([string[]]$Arguments, [Parameter(Mandatory)][pscustomobject]$Definition)

    $Arguments = ConvertTo-NovaCliArgumentArray -BoundParameters $PSBoundParameters -Arguments $Arguments
    if ($Arguments.Count -eq 0) {
        return $Definition.EmptyResult
    }

    $value = $Arguments.Count -eq 1 ? $Definition.TokenMap[$Arguments[0]] : $null
    if ($null -ne $value) {
        return $value
    }

    Invoke-NovaCliModeUnknownArgumentError -Definition $Definition -Arguments $Arguments
}

function Invoke-NovaCliModeUsageError {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$Definition, [string[]]$Arguments)

    Stop-NovaOperation -Message $Definition.Usage.Message -ErrorId $Definition.Usage.ErrorId -Category InvalidArgument -TargetObject $Arguments
}

function Invoke-NovaCliModeUnknownArgumentError {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$Definition, [string[]]$Arguments)

    if ($Arguments.Count -ne 1 -or $Definition.UnknownArgumentUsesUsageError) {
        Invoke-NovaCliModeUsageError -Definition $Definition -Arguments $Arguments
    }

    Stop-NovaOperation -Message "Unknown argument: $( $Arguments[0] )" -ErrorId 'Nova.Validation.UnknownCliArgument' -Category InvalidArgument -TargetObject $Arguments[0]
}
