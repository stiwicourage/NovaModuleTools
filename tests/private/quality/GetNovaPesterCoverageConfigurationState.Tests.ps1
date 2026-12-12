BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaConfiguredPesterCoveragePercentTarget' {
    It 'returns null when CodeCoverage is disabled' {
        Get-NovaConfiguredPesterCoveragePercentTarget -ProjectPesterSettings ([ordered]@{CodeCoverage = [ordered]@{Enabled = $false}}) | Should -BeNullOrEmpty
    }

    It 'returns the configured value as double when set' {
        Get-NovaConfiguredPesterCoveragePercentTarget -ProjectPesterSettings ([ordered]@{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 99}}) | Should -Be 99.0
    }
}

Describe 'Get-NovaDisabledPesterCoverageConfiguration' {
    It 'returns disabled coverage settings with empty paths' {
        $result = Get-NovaDisabledPesterCoverageConfiguration

        $result.Enabled | Should -BeFalse
        $result.Path | Should -BeNullOrEmpty
        $result.CoveragePercentTarget | Should -BeNullOrEmpty
    }
}

Describe 'Get-NovaPesterCoverageConfigurationState' {
    It 'returns disabled coverage settings when coverage is disabled for the workflow' {
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{
            CodeCoverage = [ordered]@{
                Enabled = $true
                CoveragePercentTarget = 99
                Path = @('src/public/*.ps1')
            }
        })

        $result = Get-NovaPesterCoverageConfigurationState -ProjectInfo $projectInfo -CoverageEnabled:$false

        $result.Enabled | Should -BeFalse
        $result.Path | Should -BeNullOrEmpty
        $result.CoveragePercentTarget | Should -BeNullOrEmpty
    }

    It 'returns configured coverage settings when coverage is enabled' {
        $projectRoot = Join-Path $TestDrive 'coverage-values-project'
        $filePath = Join-Path $projectRoot 'src/public/GetAlpha.ps1'
        New-Item -ItemType Directory -Path (Split-Path -Parent $filePath) -Force | Out-Null
        Set-Content -LiteralPath $filePath -Value '# test'
        $projectInfo = New-TestProjectInfo -ProjectRoot $projectRoot -PesterSettings ([ordered]@{
            CodeCoverage = [ordered]@{
                Enabled = $true
                CoveragePercentTarget = 99
                Path = @('src/public/*.ps1')
            }
        })

        $result = Get-NovaPesterCoverageConfigurationState -ProjectInfo $projectInfo -CoverageEnabled:$true

        $result.Enabled | Should -BeTrue
        $result.CoveragePercentTarget | Should -Be 99.0
        $result.Path | Should -Be @((Join-Path $projectRoot 'src/public/GetAlpha.ps1'))
    }
}
