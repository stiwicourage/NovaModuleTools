BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/release/InvokeNovaReleaseWorkflow.ps1')
    . (Join-Path $projectRoot 'src/private/release/GetNovaReleaseWorkflowResolvedResult.ps1')
}

Describe 'Get-NovaReleaseWorkflowResolvedResult' {
    BeforeEach {
        Mock Get-NovaReleaseWorkflowNextStepLine {@('Next step:', 'Do something')}
    }

    It 'collects project info, target, skip-tests flag, next steps and the WhatIf state' {
        $project = [pscustomobject]@{ProjectName = 'Demo'}
        $context = [pscustomobject]@{ProjectInfo = $project; PublishInvocation = [pscustomobject]@{Target = '/modules'}; SkipTestsRequested = $true}

        $result = Get-NovaReleaseWorkflowResolvedResult -WorkflowContext $context -WhatIfEnabled

        $result.ProjectInfo | Should -Be $project
        $result.PublishTarget | Should -Be '/modules'
        $result.SkipTestsRequested | Should -BeTrue
        $result.NextStepLines | Should -Be @('Next step:', 'Do something')
        $result.WhatIfEnabled | Should -BeTrue
    }

    It 'treats a missing SkipTestsRequested property as false and WhatIf as off by default' {
        $context = [pscustomobject]@{ProjectInfo = [pscustomobject]@{}; PublishInvocation = [pscustomobject]@{Target = '/modules'}}

        $result = Get-NovaReleaseWorkflowResolvedResult -WorkflowContext $context

        $result.SkipTestsRequested | Should -BeFalse
        $result.WhatIfEnabled | Should -BeFalse
    }
}
