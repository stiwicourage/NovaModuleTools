function Add-NovaCliHeaderOption {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Options, [Parameter(Mandatory)][string]$HeaderArgument)

    $separatorIndex = $HeaderArgument.IndexOf('=')
    $headerName = $separatorIndex -ge 1 ? $HeaderArgument.Substring(0, $separatorIndex).Trim() : $null
    if ([string]::IsNullOrWhiteSpace($headerName)) {
        Stop-NovaOperation -Message "Invalid header argument: $HeaderArgument. Use Name=Value." -ErrorId 'Nova.Validation.InvalidCliHeaderArgument' -Category InvalidArgument -TargetObject $HeaderArgument
    }

    $Options.Headers = $Options.ContainsKey('Headers') ? $Options.Headers : @{}
    $Options.Headers[$headerName] = $HeaderArgument.Substring($separatorIndex + 1)
}
