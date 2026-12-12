BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/GetNovaConfiguredCoveragePercentTarget.ps1')
}

Describe 'Get-NovaConfiguredCoveragePercentTarget' {
    It 'treats a blank configured coverage target as not configured' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{
                Pester = [ordered]@{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = ''}}
            }
        }

        Get-NovaConfiguredCoveragePercentTarget -WorkflowContext $workflowContext | Should -BeNullOrEmpty
    }

    It 'returns the target as a number when coverage is enabled' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{
                Pester = [ordered]@{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = '99.5'}}
            }
        }

        Get-NovaConfiguredCoveragePercentTarget -WorkflowContext $workflowContext | Should -Be 99.5
    }

    It 'returns no target when coverage is not enabled' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{
                Pester = [ordered]@{CodeCoverage = [ordered]@{Enabled = $false; CoveragePercentTarget = 90}}
            }
        }

        Get-NovaConfiguredCoveragePercentTarget -WorkflowContext $workflowContext | Should -BeNullOrEmpty
    }

    It 'prefers PesterSettings on the workflow context over the project info settings' {
        $workflowContext = [pscustomobject]@{
            PesterSettings = @{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 80}}
            ProjectInfo = [pscustomobject]@{
                Pester = [ordered]@{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 90}}
            }
        }

        Get-NovaConfiguredCoveragePercentTarget -WorkflowContext $workflowContext | Should -Be 80
    }
}
