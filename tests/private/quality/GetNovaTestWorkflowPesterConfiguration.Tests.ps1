BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaTestWorkflowPesterConfiguration' {
    It 'returns the project settings unchanged when coverage is enabled' {
        $settings = [pscustomobject]@{CodeCoverage = [pscustomobject]@{Enabled = $true}}
        Get-NovaTestWorkflowPesterConfiguration -ProjectPesterSettings $settings -CoverageEnabled:$true | Should -Be $settings
    }

    It 'returns disabled coverage settings for build validation' {
        (Get-NovaTestWorkflowPesterConfiguration -ProjectPesterSettings $null -CoverageEnabled:$false).CodeCoverage.Enabled | Should -BeFalse
    }
}
