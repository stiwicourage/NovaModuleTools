function Complete-NovaPesterExecution {
    [CmdletBinding()]
    param(
        [AllowNull()][pscustomobject]$Execution
    )

    if ($null -eq $Execution) {
        return
    }

    $powershell = Get-NovaPropertyValue -InputObject $Execution -Name 'PowerShell'
    if ($null -eq $powershell) {
        return
    }

    $powershell.Dispose()
}
