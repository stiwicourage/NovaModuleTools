function Wait-NovaPesterExecution {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][int]$TimeoutMilliseconds
    )

    return $Execution.AsyncResult.AsyncWaitHandle.WaitOne($TimeoutMilliseconds)
}
