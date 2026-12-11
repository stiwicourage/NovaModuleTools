function Get-AwesomePromptValue {
    param([Parameter(Mandatory)][object]$Ask, [Parameter(Mandatory)][string]$Name)

    if ($Ask -is [System.Collections.IDictionary]) {
        return $Ask.Contains($Name) ? $Ask[$Name] : $null
    }

    $property = $Ask.PSObject.Properties[$Name]
    return $null -eq $property ? $null : $property.Value
}
