function Get-NovaPesterPathOptionValue {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][object]$InputObject
    )

    if ($null -eq $InputObject) {
        return $null
    }

    $value = Get-NovaPesterSettingValue -InputObject $InputObject -Name 'Value'
    if ($null -ne $value) {
        return [string]$value
    }

    return [string]$InputObject
}
