function Get-NovaPesterSettingValue {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$InputObject,
        [Parameter(Mandatory)][string]$Name
    )

    if ($null -eq $InputObject) {
        return $null
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        return $InputObject.Contains($Name) ? $InputObject[$Name] : $null
    }

    return $InputObject.PSObject.Properties[$Name]?.Value
}
