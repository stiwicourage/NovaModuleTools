function Get-ProjectPreamble {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][hashtable]$ProjectData)

    if (-not $ProjectData.ContainsKey('Preamble')) {
        return @()
    }

    $preamble = $ProjectData.Preamble
    if ($preamble -is [string] -or $preamble -isnot [System.Collections.IEnumerable]) {
        Invoke-NovaProjectPreambleInvalidError -Value $preamble -Detail "found type '$( Get-ProjectJsonValueTypeName -Value $preamble )' with value $( Format-ProjectJsonValue -Value $preamble )"
    }

    $entryList = @($preamble)
    Assert-ProjectPreambleEntryList -EntryList $entryList

    return $entryList
}

function Assert-ProjectPreambleEntryList {
    [CmdletBinding()]
    param([AllowEmptyCollection()][object[]]$EntryList)

    for ($index = 0; $index -lt $EntryList.Count; $index++) {
        Assert-ProjectPreambleEntry -Entry $EntryList[$index] -Index $index
    }
}

function Assert-ProjectPreambleEntry {
    [CmdletBinding()]
    param([AllowNull()]$Entry, [Parameter(Mandatory)][int]$Index)

    if ($Entry -isnot [string]) {
        Invoke-NovaProjectPreambleInvalidError -Value $Entry -Detail "found entry at index $Index with type '$( Get-ProjectJsonValueTypeName -Value $Entry )' and value $( Format-ProjectJsonValue -Value $Entry )"
    }
}

function Invoke-NovaProjectPreambleInvalidError {
    [CmdletBinding()]
    param([AllowNull()]$Value, [Parameter(Mandatory)][string]$Detail)

    Stop-NovaOperation -Message "Invalid project.json Preamble value: expected top-level Preamble as string[] but $Detail. Preamble must be a top-level project.json array of strings." -ErrorId 'Nova.Configuration.ProjectPreambleInvalidType' -Category InvalidData -TargetObject $Value
}
