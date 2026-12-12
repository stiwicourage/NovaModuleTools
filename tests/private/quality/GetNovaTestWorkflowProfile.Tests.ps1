BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaTestWorkflowProfile' {
    It 'defaults to the unit-test profile' {
        $result = Get-NovaTestWorkflowProfile -TestOption @{}

        $result.Mode | Should -Be 'Unit'
        $result.CommandName | Should -Be 'Invoke-NovaTest'
        $result.CoverageEnabled | Should -BeTrue
    }

    It 'returns the build-validation profile when requested' {
        $result = Get-NovaTestWorkflowProfile -TestOption @{TestMode = 'BuildValidation'}

        $result.Mode | Should -Be 'BuildValidation'
        $result.CommandName | Should -Be 'Test-NovaBuild'
        $result.CoverageEnabled | Should -BeFalse
    }
}

Describe 'Get-NovaTestWorkflowMode' {
    It 'defaults to Unit when the option is absent' {
        Get-NovaTestWorkflowMode -TestOption @{} | Should -Be 'Unit'
    }

    It 'returns the requested mode when present' {
        Get-NovaTestWorkflowMode -TestOption @{TestMode = 'BuildValidation'} | Should -Be 'BuildValidation'
    }
}
