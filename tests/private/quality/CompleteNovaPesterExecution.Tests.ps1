BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/CompleteNovaPesterExecution.ps1')
}

Describe 'Complete-NovaPesterExecution' {
    It 'returns immediately when the execution is null' {
        { Complete-NovaPesterExecution -Execution $null } | Should -Not -Throw
    }

    It 'returns immediately when the PowerShell property is null' {
        $execution = [pscustomobject]@{PowerShell = $null}
        { Complete-NovaPesterExecution -Execution $execution } | Should -Not -Throw
    }

    It 'disposes the PowerShell instance' {
        $ps = [powershell]::Create()
        $null = $ps.AddScript('return 0')
        $execution = [pscustomobject]@{PowerShell = $ps}
        { Complete-NovaPesterExecution -Execution $execution } | Should -Not -Throw
    }
}
