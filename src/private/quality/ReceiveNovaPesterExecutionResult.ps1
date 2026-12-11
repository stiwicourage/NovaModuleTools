function Receive-NovaPesterExecutionResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution
    )

    $output = $Execution.PowerShell.EndInvoke($Execution.AsyncResult)
    return @($output | Select-Object -Last 1)[0]
}
