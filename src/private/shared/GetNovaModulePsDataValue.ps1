function Get-NovaModulePsDataValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Name, [object]$Module = $ExecutionContext.SessionState.Module)

    $psData = $Module.PrivateData.PSData
    if ($psData -is [hashtable]) {
        return $psData[$Name]
    }

    $property = $null -eq $psData ? $null : $psData.PSObject.Properties[$Name]
    return $null -eq $property ? $null : $property.Value
}
