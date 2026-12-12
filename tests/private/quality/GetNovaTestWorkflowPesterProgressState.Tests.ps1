BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/GetNovaTestWorkflowPesterProgressState.ps1')
}

Describe 'Get-NovaTestWorkflowPesterProgressState' {
    It 'reports discovery at the start percent until the total test count is known' {
        $state = Get-NovaTestWorkflowPesterProgressState -Execution ([pscustomobject]@{TotalTestCount = $null; CompletedTestCount = 0}) -ProgressContext ([pscustomobject]@{StartPercentComplete = 70; EndPercentComplete = 94})

        $state.Status | Should -Be 'Discovering Pester tests'
        $state.PercentComplete | Should -Be 70
    }

    It 'reports running tests with progress derived from completed and total counts' {
        $state = Get-NovaTestWorkflowPesterProgressState -Execution ([pscustomobject]@{TotalTestCount = 2; CompletedTestCount = 1}) -ProgressContext ([pscustomobject]@{StartPercentComplete = 70; EndPercentComplete = 94})

        $state.Status | Should -Be 'Running Pester tests'
        $state.PercentComplete | Should -Be 82
    }
}

Describe 'Get-NovaTestWorkflowPesterPercentComplete' {
    It 'uses discovered and completed test counts to calculate progress' {
        Get-NovaTestWorkflowPesterPercentComplete -StartPercentComplete 70 -EndPercentComplete 94 -CompletedTestCount 1 -TotalTestCount 2 | Should -Be 82
    }

    It 'stays at the start percent until discovery finds the total test count' {
        Get-NovaTestWorkflowPesterPercentComplete -StartPercentComplete 70 -EndPercentComplete 94 -CompletedTestCount 0 -TotalTestCount $null | Should -Be 70
    }

    It 'caps completed test progress at the configured end percent' {
        Get-NovaTestWorkflowPesterPercentComplete -StartPercentComplete 70 -EndPercentComplete 94 -CompletedTestCount 5 -TotalTestCount 4 | Should -Be 94
    }

    It 'returns the end percent immediately when the total test count is zero' {
        Get-NovaTestWorkflowPesterPercentComplete -StartPercentComplete 70 -EndPercentComplete 94 -CompletedTestCount 0 -TotalTestCount 0 | Should -Be 94
    }

    It 'returns the start percent when the computed value falls below the range minimum' {
        Get-NovaTestWorkflowPesterPercentComplete -StartPercentComplete 94 -EndPercentComplete 70 -CompletedTestCount 5 -TotalTestCount 4 | Should -Be 94
    }
}
