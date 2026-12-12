BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaPesterPathOptionValue' {
    It 'returns null when no option object was provided' {
        Get-NovaPesterPathOptionValue -InputObject $null | Should -BeNullOrEmpty
    }

    It 'falls back to the input string when the object has no Value property' {
        Get-NovaPesterPathOptionValue -InputObject 'artifacts/coverage.xml' | Should -Be 'artifacts/coverage.xml'
    }
}
