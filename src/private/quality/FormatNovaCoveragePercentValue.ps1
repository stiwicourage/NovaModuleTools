function Format-NovaCoveragePercentValue {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][double]$Value
    )

    return [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, '{0:0.##}', $Value)
}
