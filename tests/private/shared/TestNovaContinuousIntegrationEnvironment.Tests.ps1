BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaEnvironmentVariableValue.ps1')
    . (Join-Path $projectRoot 'src/private/shared/TestNovaContinuousIntegrationEnvironment.ps1')
}

Describe 'Test-NovaContinuousIntegrationEnvironment' {
    It 'returns <Expected> when the CI variable is <Value>' -ForEach @(
        @{ Value = 'true'; Expected = $true }
        @{ Value = 'True'; Expected = $true }
        @{ Value = '1'; Expected = $true }
        @{ Value = 'false'; Expected = $false }
        @{ Value = '0'; Expected = $false }
        @{ Value = ' '; Expected = $false }
        @{ Value = $null; Expected = $false }
    ) {
        Mock Get-NovaEnvironmentVariableValue { $Value } -ParameterFilter { $Name -eq 'CI' }

        Test-NovaContinuousIntegrationEnvironment | Should -Be $Expected
    }
}
