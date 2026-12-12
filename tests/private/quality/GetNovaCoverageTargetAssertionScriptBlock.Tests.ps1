BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    foreach ($sourcePath in 'shared/GetNovaPropertyValue', 'quality/GetNovaConfiguredCoveragePercentTarget', 'quality/GetNovaTestResultCoveragePercent', 'quality/FormatNovaCoveragePercentValue', 'quality/GetNovaTestWorkflowCommandName', 'quality/GetNovaCoverageTargetAssertionScriptBlock') {
        . (Join-Path $projectRoot "src/private/$sourcePath.ps1")
    }
}

Describe 'Get-NovaCoverageTargetAssertionScriptBlock' {
    It 'falls back to CodeCoverage as the target object when the workflow context has no test result path' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{
                Pester = [ordered]@{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 90}}
            }
        }

        $assertion = Get-NovaCoverageTargetAssertionScriptBlock -WorkflowContext $workflowContext

        $thrown = $null
        try {
            & $assertion -WorkflowContext $workflowContext -TestResult ([pscustomobject]@{Result = 'Passed'})
        } catch {
            $thrown = $_
        }

        $thrown | Should -Not -BeNullOrEmpty
        $thrown.FullyQualifiedErrorId | Should -Be 'Nova.Workflow.CodeCoveragePercentMissing'
        $thrown.TargetObject | Should -Be 'CodeCoverage'
    }

    It 'returns the pre-resolved assertion script block from the workflow context' {
        $preResolved = {param($WorkflowContext, $TestResult)}
        $workflowContext = [pscustomobject]@{CoverageTargetAssertion = [pscustomobject]@{ScriptBlock = $preResolved}}

        Get-NovaCoverageTargetAssertionScriptBlock -WorkflowContext $workflowContext | Should -Be $preResolved
    }

    It 'reports coverage below the target with the command name and test result path' {
        $workflowContext = [pscustomobject]@{
            CommandName = 'Test-NovaBuild'
            TestResultPath = '/tmp/results.xml'
            PesterSettings = @{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 90}}
        }
        $assertion = Get-NovaCoverageTargetAssertionScriptBlock -WorkflowContext $workflowContext

        $thrown = $null
        try {
            & $assertion -WorkflowContext $workflowContext -TestResult ([pscustomobject]@{CodeCoverage = [pscustomobject]@{CoveragePercent = 66.67}})
        } catch {
            $thrown = $_
        }

        $thrown.FullyQualifiedErrorId | Should -Be 'Nova.Workflow.CodeCoverageTargetNotMet'
        $thrown.Exception.Message | Should -Be 'Code coverage 66.67% did not meet the configured target 90%. Review the failing tests or coverage settings, then rerun Test-NovaBuild.'
        $thrown.TargetObject | Should -Be '/tmp/results.xml'
    }

    It 'does not throw when the measured coverage meets the target or no target is configured' {
        $met = [pscustomobject]@{PesterSettings = @{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 90}}}
        $unset = [pscustomobject]@{PesterSettings = @{}}
        $testResult = [pscustomobject]@{CodeCoverage = [pscustomobject]@{CoveragePercent = 90}}

        {& (Get-NovaCoverageTargetAssertionScriptBlock -WorkflowContext $met) -WorkflowContext $met -TestResult $testResult} | Should -Not -Throw
        {& (Get-NovaCoverageTargetAssertionScriptBlock -WorkflowContext $unset) -WorkflowContext $unset -TestResult $null} | Should -Not -Throw
    }
}
