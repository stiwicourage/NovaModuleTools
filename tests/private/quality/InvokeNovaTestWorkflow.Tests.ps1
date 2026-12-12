BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    foreach ($sourcePath in 'shared/GetNovaPropertyValue', 'quality/InvokeNovaTestWorkflow', 'quality/WriteNovaPesterExecutionOutput', 'quality/GetNovaPesterExecution', 'quality/GetNovaPesterHeartbeatInterval', 'quality/WaitNovaPesterExecution', 'quality/ReceiveNovaPesterExecutionResult', 'quality/CompleteNovaPesterExecution', 'quality/GetNovaTestWorkflowPesterProgressState', 'quality/WriteNovaTestWorkflowResult', 'quality/GetNovaCoverageTargetAssertionScriptBlock', 'quality/GetNovaTestResultCoveragePercent', 'quality/GetNovaConfiguredCoveragePercentTarget', 'quality/FormatNovaCoveragePercentValue', 'quality/GetNovaTestWorkflowCommandName') {
        . (Join-Path $projectRoot "src/private/$sourcePath.ps1")
    }

    . (Join-Path $PSScriptRoot 'InvokeNovaTestWorkflow.TestSupport.ps1')
}

Describe 'Invoke-NovaTestWorkflow' {
    BeforeEach {
        Mock Write-Message {}
        Mock Write-Warning {}
        Mock Write-Progress {}
        Mock Invoke-NovaPesterWithSuppressedProgress {[pscustomobject]@{Result = 'Passed'}}
    }

    It 'uses the pre-resolved coverage assertion after the Pester run' {
        $global:coverageAssertionRan = $false
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{ProjectName = 'NovaModuleTools'; ProjectRoot = '/tmp/nova-project'; Pester = [ordered]@{}}
            TestResultDirectory = '/tmp/nova-project/artifacts'
            CommandName = 'Invoke-NovaTest'
            TestResultPath = '/tmp/nova-project/artifacts/UnitTestResults.xml'
            PesterConfig = [pscustomobject]@{TestResult = [pscustomobject]@{OutputPath = $null}}
            TestResultArtifactWriter = [pscustomobject]@{ScriptBlock = {}}
            TestResultReportWriter = [pscustomobject]@{ScriptBlock = {}}
            CoverageTargetAssertion = [pscustomobject]@{
                ScriptBlock = {param($WorkflowContext, $TestResult) $global:coverageAssertionRan = $true}
            }
        }

        try {
            Mock Test-Path {$true}

            {Invoke-NovaTestWorkflow -WorkflowContext $workflowContext} | Should -Not -Throw
            $global:coverageAssertionRan | Should -BeTrue
            Assert-MockCalled Write-Message -Times 4
            Assert-MockCalled Write-Progress -Times 4
            Assert-MockCalled Write-Progress -Times 1 -ParameterFilter {
                $Status -eq 'Preparing the test result directory' -and $PercentComplete -eq 40
            }
            Assert-MockCalled Write-Progress -Times 1 -ParameterFilter {
                $Status -eq 'Writing the test result report' -and $PercentComplete -eq 96
            }
            Assert-MockCalled Write-Progress -Times 1 -ParameterFilter {
                $Status -eq 'Checking the configured code coverage target' -and $PercentComplete -eq 99
            }
            Assert-MockCalled Write-Progress -Times 1 -ParameterFilter {$Completed}
            Assert-MockCalled Invoke-NovaPesterWithSuppressedProgress -Times 1 -ParameterFilter {
                $ProjectRoot -eq '/tmp/nova-project'
            }
            Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
                $Text -eq 'Pester tests passed for NovaModuleTools' -and $color -eq 'Green'
            }
            Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
                $Text -eq 'Publish-NovaModule -Local'
            }
        } finally {
            Remove-Variable -Name coverageAssertionRan -Scope Global -ErrorAction SilentlyContinue
        }
    }

    It 'reports coverage target failures clearly for <Name>' -ForEach @(
        @{
            Name = 'coverage below target'
            PesterResult = [pscustomobject]@{Result = 'Passed'; CodeCoverage = [pscustomobject]@{CoveragePercent = 66.67}}
            ExpectedMessage = 'Code coverage 66.67% did not meet the configured target 90%. Review the failing tests or coverage settings, then rerun Invoke-NovaTest.'
            ExpectedErrorId = 'Nova.Workflow.CodeCoverageTargetNotMet'
            ExpectedCategory = [System.Management.Automation.ErrorCategory]::InvalidOperation
        }
        @{
            Name = 'missing measured coverage'
            PesterResult = [pscustomobject]@{Result = 'Passed'}
            ExpectedMessage = 'Code coverage target 90% is configured, but the Pester result did not include a coverage percentage. Review the coverage settings in project.json and the test result file at /tmp/nova-project/artifacts/UnitTestResults.xml.'
            ExpectedErrorId = 'Nova.Workflow.CodeCoveragePercentMissing'
            ExpectedCategory = [System.Management.Automation.ErrorCategory]::InvalidData
        }
    ) {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{
                ProjectName = 'NovaModuleTools'
                Pester = [ordered]@{CodeCoverage = [ordered]@{Enabled = $true; CoveragePercentTarget = 90}}
            }
            TestResultDirectory = '/tmp/nova-project/artifacts'
            CommandName = 'Invoke-NovaTest'
            TestResultPath = '/tmp/nova-project/artifacts/UnitTestResults.xml'
            PesterConfig = [pscustomobject]@{TestResult = [pscustomobject]@{OutputPath = $null}}
            TestResultArtifactWriter = [pscustomobject]@{ScriptBlock = {}}
            TestResultReportWriter = [pscustomobject]@{ScriptBlock = {}}
        }

        Mock Test-Path {$true}
        Mock Invoke-NovaPesterWithSuppressedProgress {$PesterResult}.GetNewClosure()

        $thrown = $null
        try {Invoke-NovaTestWorkflow -WorkflowContext $workflowContext} catch {$thrown = $_}

        $thrown | Should -Not -BeNullOrEmpty
        $thrown.Exception.Message | Should -Be $ExpectedMessage
        $thrown.FullyQualifiedErrorId | Should -Be $ExpectedErrorId
        $thrown.CategoryInfo.Category | Should -Be $ExpectedCategory
        $thrown.TargetObject | Should -Be '/tmp/nova-project/artifacts/UnitTestResults.xml'
    }

    It 'does not enforce a coverage threshold when project.json does not configure one' {
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{ProjectName = 'NovaModuleTools'; Pester = [ordered]@{}}
            TestResultDirectory = '/tmp/nova-project/artifacts'
            CommandName = 'Invoke-NovaTest'
            TestResultPath = '/tmp/nova-project/artifacts/UnitTestResults.xml'
            PesterConfig = [pscustomobject]@{TestResult = [pscustomobject]@{OutputPath = $null}}
            TestResultArtifactWriter = [pscustomobject]@{ScriptBlock = {}}
            TestResultReportWriter = [pscustomobject]@{ScriptBlock = {}}
        }

        Mock Test-Path {$true}
        Mock Invoke-NovaPesterWithSuppressedProgress {
            [pscustomobject]@{Result = 'Passed'; CodeCoverage = [pscustomobject]@{CoveragePercent = 10}}
        }

        {Invoke-NovaTestWorkflow -WorkflowContext $workflowContext} | Should -Not -Throw
        $workflowContext.PesterConfig.TestResult.OutputPath | Should -Be '/tmp/nova-project/artifacts/UnitTestResults.xml'
        Assert-MockCalled Write-Message -Times 5
        Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
            $Text -eq 'Measured code coverage: 10%'
        }
    }

    It 'handles workflow execution control for <Name>' -ForEach @(
        @{
            Name = 'a requested build'
            BuildRequested = $true
            WorkflowParams = @{}
            ShouldRun = $true
            PesterResult = [pscustomobject]@{Result = 'Passed'}
            ExpectedBuildCalls = 1
            ExpectedPesterCalls = 1
            ExpectedErrorId = $null
            ExpectedMessageCount = 4
        }
        @{
            Name = 'an explicit ShouldRun=false'
            BuildRequested = $false
            WorkflowParams = @{}
            ShouldRun = $false
            PesterResult = [pscustomobject]@{Result = 'Passed'}
            ExpectedBuildCalls = 0
            ExpectedPesterCalls = 0
            ExpectedErrorId = $null
            ExpectedMessageCount = 0
        }
        @{
            Name = 'a WhatIf workflow parameter'
            BuildRequested = $false
            WorkflowParams = @{WhatIf = $true}
            ShouldRun = $true
            PesterResult = [pscustomobject]@{Result = 'Passed'}
            ExpectedBuildCalls = 0
            ExpectedPesterCalls = 0
            ExpectedErrorId = $null
            ExpectedMessageCount = 4
        }
        @{
            Name = 'a failed Pester result'
            BuildRequested = $false
            WorkflowParams = @{}
            ShouldRun = $true
            PesterResult = [pscustomobject]@{Result = 'Failed'}
            ExpectedBuildCalls = 0
            ExpectedPesterCalls = 1
            ExpectedErrorId = 'Nova.Workflow.TestRunFailed'
            ExpectedMessageCount = 0
        }
    ) {
        $workflowContext = New-NovaInvokeNovaTestWorkflowContext -Option @{
            BuildRequested = $BuildRequested
            WorkflowParams = $WorkflowParams
        }
        Mock Invoke-NovaBuild {}
        Mock Test-Path {$true}
        Mock Invoke-NovaPesterWithSuppressedProgress {$PesterResult}

        $thrown = $null
        try {
            if ($ShouldRun) {
                Invoke-NovaTestWorkflow -WorkflowContext $workflowContext
            }
            else {
                Invoke-NovaTestWorkflow -WorkflowContext $workflowContext -ShouldRun:$false
            }
        } catch {
            $thrown = $_
        }

        if ($ExpectedErrorId) {
            $thrown | Should -Not -BeNullOrEmpty
            $thrown.FullyQualifiedErrorId | Should -Be $ExpectedErrorId
            if ($ExpectedErrorId -eq 'Nova.Workflow.TestRunFailed') {
                $thrown.Exception.Message | Should -Be "Pester reported one or more failing tests. Review the output above and the test result file at $( $workflowContext.TestResultPath ), then rerun Invoke-NovaTest."
            }
        }
        else {
            $thrown | Should -BeNullOrEmpty
        }

        Should -Invoke Invoke-NovaBuild -Times $ExpectedBuildCalls
        Should -Invoke Invoke-NovaPesterWithSuppressedProgress -Times $ExpectedPesterCalls
        Assert-MockCalled Write-Message -Times $ExpectedMessageCount
    }

    It 'creates the artifact directory when it does not exist' {
        $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid())
        $workflowContext = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{ProjectName = 'NovaModuleTools'; Pester = [ordered]@{}}
            TestResultDirectory = $tempDir
            CommandName = 'Invoke-NovaTest'
            TestResultPath = (Join-Path $tempDir 'UnitTestResults.xml')
            PesterConfig = [pscustomobject]@{TestResult = [pscustomobject]@{OutputPath = $null}}
            TestResultArtifactWriter = [pscustomobject]@{ScriptBlock = {}}
            TestResultReportWriter = [pscustomobject]@{ScriptBlock = {}}
        }
        Mock Invoke-NovaPesterWithSuppressedProgress {[pscustomobject]@{Result = 'Passed'}}
        try {
            Invoke-NovaTestWorkflow -WorkflowContext $workflowContext
            Test-Path -LiteralPath $tempDir | Should -BeTrue
        } finally {
            Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    It 'writes a test plan summary in WhatIf mode after previewing the nested build step' {
        $workflowContext = New-NovaInvokeNovaTestWorkflowContext -Option @{
            BuildRequested = $true
            WorkflowParams = @{WhatIf = $true}
            PesterSettings = @{
                CodeCoverage = [ordered]@{
                    Enabled = $true
                    CoveragePercentTarget = 99
                }
            }
        }
        Mock Invoke-NovaBuild {}
        Mock Invoke-NovaPesterWithSuppressedProgress {}

        Invoke-NovaTestWorkflow -WorkflowContext $workflowContext

        Should -Invoke Invoke-NovaBuild -Times 1
        Should -Invoke Invoke-NovaPesterWithSuppressedProgress -Times 0
        Assert-MockCalled Write-Message -Times 5
        Assert-MockCalled Write-Progress -Times 2
        Assert-MockCalled Write-Progress -Times 1 -ParameterFilter {
            $Status -eq 'Previewing the build-before-test workflow' -and $PercentComplete -eq 20
        }
        Assert-MockCalled Write-Progress -Times 1 -ParameterFilter {$Completed}
        Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
            $Text -eq 'Test plan ready for NovaModuleTools' -and $color -eq 'Green'
        }
        Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
            $Text -eq 'Configured coverage target: 99%'
        }
        Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
            $Text -eq 'Run Invoke-NovaTest without -WhatIf when you are ready to execute the test workflow.'
        }
    }

    It 'warns and skips execution when no build-validation integration tests were discovered' {
        $workflowContext = New-NovaInvokeNovaTestWorkflowContext -Option @{
            BuildRequested = $true
            CommandName = 'Test-NovaBuild'
        }
        $workflowContext | Add-Member -NotePropertyName TestsDiscovered -NotePropertyValue $false
        $workflowContext | Add-Member -NotePropertyName TestDiscoveryMessageLines -NotePropertyValue @(
            "No build-validation integration tests matching '*.Integration.Tests.ps1' were discovered for NovaModuleTools."
            'Test-NovaBuild expects build-validation tests under the tests folder, for example /tmp/nova-project/tests/public/Get-CommandName.Integration.Tests.ps1.'
            'Add at least one *.Integration.Tests.ps1 file, then rerun Test-NovaBuild.'
            'Use Invoke-NovaTest for unit tests and Test-NovaBuild for build-validation integration tests.'
        )
        Mock Invoke-NovaBuild {}
        Mock Invoke-NovaPesterWithSuppressedProgress {}

        { Invoke-NovaTestWorkflow -WorkflowContext $workflowContext } | Should -Not -Throw

        Should -Invoke Invoke-NovaBuild -Times 1
        Should -Invoke Invoke-NovaPesterWithSuppressedProgress -Times 0
        Should -Invoke Write-Warning -Times 1 -ParameterFilter {
            $Message -eq "No build-validation integration tests matching '*.Integration.Tests.ps1' were discovered for NovaModuleTools."
        }
        Assert-MockCalled Write-Message -Times 3
        Assert-MockCalled Write-Message -Times 1 -ParameterFilter {
            $Text -eq 'Use Invoke-NovaTest for unit tests and Test-NovaBuild for build-validation integration tests.'
        }
    }

}

Describe 'Invoke-NovaPesterWithSuppressedProgress' {
    BeforeEach {
        $script:outputCallCount = 0
        Mock Complete-NovaPesterExecution {}
    }

    It 'writes progress from discovered and completed tests until the Pester execution completes' {
        $execution = [pscustomobject]@{
            PowerShell = [pscustomobject]@{}
            AsyncResult = [pscustomobject]@{}
            CompletedTestCount = 0
            TotalTestCount = $null
            LastProgressStatus = $null
            LastProgressPercentComplete = $null
        }
        $waitResults = [System.Collections.Queue]::new()
        $waitResults.Enqueue($false)
        $waitResults.Enqueue($false)
        $waitResults.Enqueue($true)

        Mock Write-Progress {}
        Mock Get-NovaPesterExecution {$execution}
        Mock Wait-NovaPesterExecution {$waitResults.Dequeue()}
        Mock Receive-NovaPesterExecutionResult {[pscustomobject]@{Result = 'Passed'}}
        Mock Write-NovaPesterExecutionOutput {
            switch ($script:outputCallCount) {
                0 {$Execution.TotalTestCount = 2}
                1 {$Execution.CompletedTestCount = 1}
                2 {$Execution.CompletedTestCount = 2}
            }

            $script:outputCallCount += 1
        }

        $configuration = [pscustomobject]@{
            PesterModuleSpecification = [pscustomobject]@{
                FullyQualifiedName = @{
                    ModuleName = 'Pester'
                    RequiredVersion = '5.10.0'
                }
            }
        }

        $result = Invoke-NovaPesterWithSuppressedProgress -Configuration $configuration -ProgressContext ([pscustomobject]@{
            Activity = 'Running Nova test workflow'
            StartPercentComplete = 70
            EndPercentComplete = 94
            HeartbeatMilliseconds = 2000
        })

        $result.Result | Should -Be 'Passed'
        Should -Invoke Get-NovaPesterExecution -Times 1 -ParameterFilter {
            $ModuleSpecification.FullyQualifiedName.ModuleName -eq 'Pester' -and
                    $ModuleSpecification.FullyQualifiedName.RequiredVersion -eq '5.10.0'
        }
        Should -Invoke Wait-NovaPesterExecution -Times 3
        Should -Invoke Write-NovaPesterExecutionOutput -Times 3
        Should -Invoke Receive-NovaPesterExecutionResult -Times 1
        Should -Invoke Complete-NovaPesterExecution -Times 1
        Should -Invoke Write-Progress -Times 1 -ParameterFilter {
            $Status -eq 'Discovering Pester tests' -and $PercentComplete -eq 70
        }
        Should -Invoke Write-Progress -Times 1 -ParameterFilter {
            $Status -eq 'Running Pester tests' -and $PercentComplete -eq 70
        }
        Should -Invoke Write-Progress -Times 1 -ParameterFilter {
            $Status -eq 'Running Pester tests' -and $PercentComplete -eq 82
        }
        Should -Invoke Write-Progress -Times 1 -ParameterFilter {
            $Status -eq 'Running Pester tests' -and $PercentComplete -eq 94
        }
    }

    It 'stops the async execution when receiving the Pester result throws' {
        $execution = [pscustomobject]@{
            PowerShell = [pscustomobject]@{}
            AsyncResult = [pscustomobject]@{}
            CompletedTestCount = 0
            TotalTestCount = $null
            LastProgressStatus = $null
            LastProgressPercentComplete = $null
        }

        Mock Write-Progress {}
        Mock Get-NovaPesterExecution {$execution}
        Mock Wait-NovaPesterExecution {$true}
        Mock Receive-NovaPesterExecutionResult {throw 'boom'}
        Mock Write-NovaPesterExecutionOutput {}

        { Invoke-NovaPesterWithSuppressedProgress -Configuration ([pscustomobject]@{}) -ProgressContext ([pscustomobject]@{
                Activity = 'Running Nova test workflow'
                StartPercentComplete = 70
                EndPercentComplete = 94
            }) } | Should -Throw
        Should -Invoke Write-NovaPesterExecutionOutput -Times 1
        Should -Invoke Complete-NovaPesterExecution -Times 1
    }
}
