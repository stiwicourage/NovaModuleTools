BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/quality/FormatNovaCoveragePercentValue.ps1')
}

Describe 'Format-NovaCoveragePercentValue' {
    It 'formats <Value> as <Expected> using the invariant culture' -ForEach @(
        @{Value = 66.666; Expected = '66.67'}
        @{Value = 90; Expected = '90'}
        @{Value = 99.5; Expected = '99.5'}
    ) {
        Format-NovaCoveragePercentValue -Value $Value | Should -Be $Expected
    }
}
