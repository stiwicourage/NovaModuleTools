BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/GetNovaPesterExecution.ps1')
}

Describe 'Get-NovaPesterExecution' {
    It 'returns an execution object with the expected initial properties' {
        $execution = $null
        try {
            $execution = Get-NovaPesterExecution -Configuration ([pscustomobject]@{}) -ModuleSpecification ([pscustomobject]@{
                FullyQualifiedName = @{
                    ModuleName = 'Pester'
                    RequiredVersion = '5.10.0'
                }
            })
            $execution.PowerShell | Should -Not -BeNullOrEmpty
            $execution.AsyncResult | Should -Not -BeNullOrEmpty
            $execution.CompletedTestCount | Should -Be 0
            $execution.NextInformationRecordIndex | Should -Be 0
            $execution.TotalTestCount | Should -BeNullOrEmpty
            $execution.LastProgressStatus | Should -BeNullOrEmpty
            $execution.LastProgressPercentComplete | Should -BeNullOrEmpty

            $commands = $execution.PowerShell.Commands.Commands
            $commands.Count | Should -Be 1
            $commands[0].Parameters[1].Value.ModuleName | Should -Be 'Pester'
            $commands[0].Parameters[1].Value.RequiredVersion | Should -Be '5.10.0'
        } finally {
            if ($null -ne $execution -and $null -ne $execution.PowerShell) {
                $execution.PowerShell.Dispose()
            }
        }
    }
}
