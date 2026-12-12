function Add-NovaPowerShellScriptInput {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PowerShell, [Parameter(Mandatory)][string]$Script, [object[]]$ArgumentList = @())

    $null = $PowerShell.AddScript($Script)
    foreach ($argument in $ArgumentList) {
        $null = $PowerShell.AddArgument($argument)
    }
}

function Invoke-NovaPowerShellStopQuietly {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PowerShell)

    try {
        $PowerShell.Stop()
    } catch {
        $null = $_
    }
}

function Get-NovaPowerShellScriptResult {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PowerShell, [Parameter(Mandatory)][object]$AsyncResult)

    try {
        return $PowerShell.EndInvoke($AsyncResult) | Select-Object -First 1
    } catch {
        return $null
    }
}

function Invoke-NovaPowerShellScriptAttempt {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PowerShell, [Parameter(Mandatory)][string]$Script, [object[]]$ArgumentList = @(), [int]$TimeoutMilliseconds = 3000)

    Add-NovaPowerShellScriptInput -PowerShell $PowerShell -Script $Script -ArgumentList $ArgumentList
    $asyncResult = $PowerShell.BeginInvoke()
    if ($asyncResult.AsyncWaitHandle.WaitOne($TimeoutMilliseconds)) {
        return Get-NovaPowerShellScriptResult -PowerShell $PowerShell -AsyncResult $asyncResult
    }

    Invoke-NovaPowerShellStopQuietly -PowerShell $PowerShell
    return $null
}

function Invoke-NovaPowerShellScriptWithTimeout {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Script, [object[]]$ArgumentList = @(), [int]$TimeoutMilliseconds = 3000, [scriptblock]$PowerShellFactory = {[powershell]::Create()})

    $powershell = & $PowerShellFactory
    try {
        return Invoke-NovaPowerShellScriptAttempt -PowerShell $powershell -Script $Script -ArgumentList $ArgumentList -TimeoutMilliseconds $TimeoutMilliseconds
    } finally {
        $powershell.Dispose()
    }
}
