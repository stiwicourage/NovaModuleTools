BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/quality/ReceiveNovaPesterExecutionResult.ps1')
}

Describe 'Receive-NovaPesterExecutionResult' {
    It 'returns the last output object from the completed execution' {
        $ps = [powershell]::Create()
        $null = $ps.AddScript('[pscustomobject]@{Result = "Passed"}')
        $asyncResult = $ps.BeginInvoke()
        $execution = [pscustomobject]@{PowerShell = $ps; AsyncResult = $asyncResult}
        try {
            $null = $asyncResult.AsyncWaitHandle.WaitOne(30000)
            $result = Receive-NovaPesterExecutionResult -Execution $execution
            $result.Result | Should -Be 'Passed'
        } finally {
            $ps.Dispose()
        }
    }
}
