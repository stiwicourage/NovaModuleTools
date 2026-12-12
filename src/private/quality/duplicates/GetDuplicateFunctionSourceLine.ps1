function Get-DuplicateFunctionSourceLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][string]$Key, [hashtable]$SourceIndex)

    if (-not $SourceIndex -or -not $SourceIndex.ContainsKey($Key)) {
        return @()
    }

    $sourceLine = foreach ($src in ($SourceIndex[$Key] | Sort-Object Path, Line)) {
        "    - {0}:{1}" -f $src.Path, $src.Line
    }

    return @('  - source files:') + @($sourceLine)
}
