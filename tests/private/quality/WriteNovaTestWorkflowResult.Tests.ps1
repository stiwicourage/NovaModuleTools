BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    foreach ($sourcePath in 'shared/GetNovaPropertyValue', 'quality/GetNovaConfiguredCoveragePercentTarget', 'quality/GetNovaTestResultCoveragePercent', 'quality/FormatNovaCoveragePercentValue', 'quality/GetNovaTestWorkflowCommandName', 'quality/WriteNovaTestWorkflowResult') {
        . (Join-Path $projectRoot "src/private/$sourcePath.ps1")
    }

    function Write-Message {param([string]$Text, [string]$color)}
}

Describe 'Get-NovaTestWorkflowCoverageMessage' {
    It 'includes the measured and configured coverage values when both are available' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{
                Pester = [ordered]@{
                    CodeCoverage = [ordered]@{
                        Enabled = $true
                        CoveragePercentTarget = 90
                    }
                }
            }
        }

        $testResult = [pscustomobject]@{
            CodeCoverage = [pscustomobject]@{
                CoveragePercent = 66.67
            }
        }

        Get-NovaTestWorkflowCoverageMessage -WorkflowContext $workflowContext -TestResult $testResult | Should -Be 'Measured code coverage: 66.67% (target: 90%)'
    }

    It 'omits the target suffix when no coverage target is configured' {
        $workflowContext = [pscustomobject]@{ProjectInfo = [pscustomobject]@{Pester = [ordered]@{}}}
        $testResult = [pscustomobject]@{CodeCoverage = [pscustomobject]@{CoveragePercent = 10}}

        Get-NovaTestWorkflowCoverageMessage -WorkflowContext $workflowContext -TestResult $testResult | Should -Be 'Measured code coverage: 10%'
    }

    It 'returns no message when no coverage was measured' {
        $workflowContext = [pscustomobject]@{ProjectInfo = [pscustomobject]@{Pester = [ordered]@{}}}

        Get-NovaTestWorkflowCoverageMessage -WorkflowContext $workflowContext -TestResult ([pscustomobject]@{}) | Should -BeNullOrEmpty
    }

    It 'reports only the configured target in WhatIf mode' {
        $workflowContext = [pscustomobject]@{
            PesterSettings = @{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 99}}
        }

        Get-NovaTestWorkflowCoverageMessage -WorkflowContext $workflowContext -TestResult $null -WhatIfEnabled | Should -Be 'Configured coverage target: 99%'
    }

    It 'returns no message in WhatIf mode when no coverage target is configured' {
        $workflowContext = [pscustomobject]@{PesterSettings = @{}}

        Get-NovaTestWorkflowCoverageMessage -WorkflowContext $workflowContext -TestResult $null -WhatIfEnabled | Should -BeNullOrEmpty
    }
}

Describe 'Write-NovaTestWorkflowResult' {
    BeforeEach {
        Mock Write-Message {}
    }

    It 'writes the passed status, results file, coverage line, and publish next step' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{ProjectName = 'NovaModuleTools'; Pester = [ordered]@{}}
            TestResultPath = '/tmp/nova-project/artifacts/UnitTestResults.xml'
        }
        $testResult = [pscustomobject]@{CodeCoverage = [pscustomobject]@{CoveragePercent = 10}}

        Write-NovaTestWorkflowResult -WorkflowContext $workflowContext -TestResult $testResult

        Should -Invoke Write-Message -Times 5
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Pester tests passed for NovaModuleTools' -and $color -eq 'Green'}
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Results file: /tmp/nova-project/artifacts/UnitTestResults.xml'}
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Measured code coverage: 10%'}
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Next step:'}
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Publish-NovaModule -Local'}
    }

    It 'writes the test plan status and the command-specific next step in WhatIf mode' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{ProjectName = 'NovaModuleTools'; Pester = [ordered]@{}}
            CommandName = 'Test-NovaBuild'
            TestResultPath = '/tmp/nova-project/artifacts/BuildValidationResults.xml'
        }

        Write-NovaTestWorkflowResult -WorkflowContext $workflowContext -TestResult $null -WhatIfEnabled

        Should -Invoke Write-Message -Times 4
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Test plan ready for NovaModuleTools' -and $color -eq 'Green'}
        Should -Invoke Write-Message -Times 1 -ParameterFilter {$Text -eq 'Run Test-NovaBuild without -WhatIf when you are ready to execute the test workflow.'}
    }
}
