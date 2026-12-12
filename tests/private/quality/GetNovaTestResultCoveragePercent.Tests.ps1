BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/GetNovaTestResultCoveragePercent.ps1')
}

Describe 'Get-NovaTestResultCoveragePercent' {
    It 'returns the measured coverage percent as a number' {
        $testResult = [pscustomobject]@{CodeCoverage = [pscustomobject]@{CoveragePercent = '66.67'}}

        Get-NovaTestResultCoveragePercent -TestResult $testResult | Should -Be 66.67
    }

    It 'returns $null when <Name>' -ForEach @(
        @{Name = 'the test result is null'; TestResult = $null}
        @{Name = 'the test result has no code coverage'; TestResult = [pscustomobject]@{Result = 'Passed'}}
        @{Name = 'the coverage percent is blank'; TestResult = [pscustomobject]@{CodeCoverage = [pscustomobject]@{CoveragePercent = ' '}}}
    ) {
        Get-NovaTestResultCoveragePercent -TestResult $TestResult | Should -BeNullOrEmpty
    }
}
