function Format-DuplicateFunctionErrorMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Psm1Path, [Parameter(Mandatory)][object[]]$DuplicateGroup, [hashtable]$SourceIndex)

    $lines = New-Object 'System.Collections.Generic.List[string]'
    $lines.Add("Duplicate top-level function names detected in built module: $Psm1Path")

    foreach ($dup in ($DuplicateGroup | Sort-Object -Property Name)) {
        $lines.AddRange([string[]]@(Get-NovaDuplicateFunctionGroupLine -Group $dup -SourceIndex $SourceIndex))
    }

    return ($lines -join "`n")
}

function Get-NovaDuplicateFunctionGroupLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][object]$Group, [hashtable]$SourceIndex)

    $lines = [System.Collections.Generic.List[string]]@('', "- $($Group.Group[0].Name)")
    foreach ($occurrence in ($Group.Group | Sort-Object {$_.Extent.StartLineNumber})) {
        $lines.Add(("  - dist line {0}" -f $occurrence.Extent.StartLineNumber))
    }

    $lines.AddRange([string[]]@(Get-DuplicateFunctionSourceLine -Key ('' + $Group.Name) -SourceIndex $SourceIndex))

    return @($lines)
}
