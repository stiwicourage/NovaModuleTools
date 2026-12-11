BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/quality/WaitNovaPesterExecution.ps1')
}

Describe 'Wait-NovaPesterExecution' {
    It 'returns true when the async operation completes within the timeout' {
        $ps = [powershell]::Create()
        $null = $ps.AddScript('return 0')
        $asyncResult = $ps.BeginInvoke()
        $execution = [pscustomobject]@{PowerShell = $ps; AsyncResult = $asyncResult}
        try {
            $result = Wait-NovaPesterExecution -Execution $execution -TimeoutMilliseconds 30000
            $result | Should -BeTrue
        } finally {
            $ps.Dispose()
        }
    }
}
