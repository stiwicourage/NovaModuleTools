function Invoke-NovaTestWorkflow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun
    )

    $progressActivity = 'Running Nova test workflow'
    $whatIfEnabled = Test-NovaWhatIfWorkflowContext -WorkflowContext $WorkflowContext
    $shouldRunWorkflow = Test-NovaTestWorkflowShouldRun -WorkflowContext $WorkflowContext -BoundParameters $PSBoundParameters -ShouldRun:$ShouldRun

    $outcome = Invoke-NovaTestWorkflowWithProgress -WorkflowContext $WorkflowContext -Activity $progressActivity -WhatIfEnabled:$whatIfEnabled -ShouldRun:$shouldRunWorkflow
    if ($outcome.WriteResult) {
        Write-NovaTestWorkflowResult -WorkflowContext $WorkflowContext -TestResult $outcome.TestResult
    }
}

function Invoke-NovaTestWorkflowWithProgress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity,
        [switch]$WhatIfEnabled,
        [switch]$ShouldRun
    )

    try {
        return Invoke-NovaTestWorkflowBody -WorkflowContext $WorkflowContext -Activity $Activity -WhatIfEnabled:$WhatIfEnabled -ShouldRun:$ShouldRun
    } finally {
        Write-Progress -Activity $Activity -Completed
    }
}

function Invoke-NovaTestWorkflowBody {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity,
        [switch]$WhatIfEnabled,
        [switch]$ShouldRun
    )

    Invoke-NovaTestWorkflowBuildStep -WorkflowContext $WorkflowContext -Activity $Activity -WhatIfEnabled:$WhatIfEnabled
    if (Test-NovaTestWorkflowHasDiscoveredTest -WorkflowContext $WorkflowContext) {
        return Get-NovaTestWorkflowRunOutcome -WorkflowContext $WorkflowContext -Activity $Activity -WhatIfEnabled:$WhatIfEnabled -ShouldRun:$ShouldRun
    }

    Write-NovaTestWorkflowNoTestsDiscoveredResult -WorkflowContext $WorkflowContext
    return [pscustomobject]@{WriteResult = $false; TestResult = $null}
}

function Get-NovaTestWorkflowRunOutcome {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity,
        [switch]$WhatIfEnabled,
        [switch]$ShouldRun
    )

    if (-not $ShouldRun) {
        Write-NovaTestWorkflowPreviewResult -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled
        return [pscustomobject]@{WriteResult = $false; TestResult = $null}
    }

    return [pscustomobject]@{WriteResult = $true; TestResult = (Invoke-NovaTestWorkflowExecution -WorkflowContext $WorkflowContext -Activity $Activity)}
}

function Invoke-NovaTestWorkflowExecution {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity
    )

    $coverageTargetAssertion = Initialize-NovaTestWorkflowRun -WorkflowContext $WorkflowContext -Activity $Activity
    $testResult = Invoke-NovaTestWorkflowPesterRun -WorkflowContext $WorkflowContext -Activity $Activity

    Write-NovaTestWorkflowReport -WorkflowContext $WorkflowContext -Activity $Activity -TestResult $testResult

    Invoke-NovaTestWorkflowStep -Activity $Activity -Status 'Checking the configured code coverage target' -PercentComplete 99 -Action {
        & $coverageTargetAssertion -WorkflowContext $WorkflowContext -TestResult $testResult
    }

    return $testResult
}

function Write-NovaTestWorkflowReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity,
        [Parameter(Mandatory)][object]$TestResult
    )

    Invoke-NovaTestWorkflowStep -Activity $Activity -Status 'Writing the test result report' -PercentComplete 96 -Action {
        & $WorkflowContext.TestResultArtifactWriter.ScriptBlock -TestResult $TestResult -OutputPath $WorkflowContext.TestResultPath -ReportWriter $WorkflowContext.TestResultReportWriter.ScriptBlock
    }

    Assert-NovaTestWorkflowPassed -WorkflowContext $WorkflowContext -TestResult $TestResult
}

function Initialize-NovaTestWorkflowRun {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity
    )

    Invoke-NovaTestWorkflowStep -Activity $Activity -Status 'Preparing the test result directory' -PercentComplete 40 -Action {
        Initialize-NovaPesterArtifactDirectory -WorkflowContext $WorkflowContext
    }

    $WorkflowContext.PesterConfig.TestResult.OutputPath = $WorkflowContext.TestResultPath
    return Get-NovaCoverageTargetAssertionScriptBlock -WorkflowContext $WorkflowContext
}

function Invoke-NovaTestWorkflowPesterRun {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity
    )

    $testProgressContext = [pscustomobject]@{
        Activity = $Activity
        StartPercentComplete = 70
        EndPercentComplete = 94
    }

    return Invoke-NovaPesterWithSuppressedProgress -Configuration $WorkflowContext.PesterConfig -ProgressContext $testProgressContext -ProjectRoot $WorkflowContext.ProjectInfo.ProjectRoot
}

function Assert-NovaTestWorkflowPassed {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][object]$TestResult
    )

    if ($TestResult.Result -ne 'Passed') {
        Stop-NovaOperation -Message (Get-NovaTestWorkflowFailureMessage -WorkflowContext $WorkflowContext) -ErrorId 'Nova.Workflow.TestRunFailed' -Category InvalidOperation -TargetObject $WorkflowContext.TestResultPath
    }
}

function Invoke-NovaTestWorkflowBuildStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Activity,
        [switch]$WhatIfEnabled
    )

    if (-not (Test-NovaTestWorkflowBuildRequested -WorkflowContext $WorkflowContext)) {
        return
    }

    $buildCommandParameters = Get-NovaBuildCommandParameterMap -WorkflowParams (Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'WorkflowParams') -OverrideWarningRequested:(($WorkflowContext.PSObject.Properties.Name -contains 'OverrideWarningRequested') -and $WorkflowContext.OverrideWarningRequested)
    Invoke-NovaTestWorkflowStep -Activity $Activity -Status (Get-NovaTestWorkflowBuildStatus -WhatIfEnabled:$WhatIfEnabled) -PercentComplete 20 -Action {
        Invoke-NovaBuild @buildCommandParameters
    }
}

function Write-NovaTestWorkflowPreviewResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    if (-not $WhatIfEnabled) {
        return
    }

    Write-NovaTestWorkflowResult -WorkflowContext $WorkflowContext -WhatIfEnabled
}

function Write-NovaTestWorkflowNoTestsDiscoveredResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $messageLines = @(Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'TestDiscoveryMessageLines')
    if ($messageLines.Count -eq 0) {
        return
    }

    Write-Warning $messageLines[0]
    foreach ($line in $messageLines | Select-Object -Skip 1) {
        Write-Message $line
    }
}

function Invoke-NovaTestWorkflowStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Activity,
        [Parameter(Mandatory)][string]$Status,
        [Parameter(Mandatory)][int]$PercentComplete,
        [Parameter(Mandatory)][scriptblock]$Action
    )

    Write-Progress -Activity $Activity -Status $Status -PercentComplete $PercentComplete
    & $Action
}

function Get-NovaTestWorkflowBuildStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        return 'Previewing the build-before-test workflow'
    }

    return 'Building the current project state'
}

function Get-NovaTestWorkflowFailureMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $commandName = Get-NovaTestWorkflowCommandName -WorkflowContext $WorkflowContext
    return "Pester reported one or more failing tests. Review the output above and the test result file at $( $WorkflowContext.TestResultPath ), then rerun $commandName."
}

function Test-NovaTestWorkflowHasDiscoveredTest {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.PSObject.Properties.Name -notcontains 'TestsDiscovered') {
        return $true
    }

    return [bool]$WorkflowContext.TestsDiscovered
}

function Test-NovaTestWorkflowBuildRequested {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    return [bool](Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'BuildRequested')
}

function Test-NovaTestWorkflowShouldRun {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][hashtable]$BoundParameters,
        [switch]$ShouldRun
    )

    if ( $BoundParameters.ContainsKey('ShouldRun')) {
        return $ShouldRun.IsPresent
    }

    return -not (Test-NovaWhatIfWorkflowContext -WorkflowContext $WorkflowContext)
}

function Test-NovaWhatIfWorkflowContext {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $workflowParams = Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'WorkflowParams'
    return [bool](Get-NovaPropertyValue -InputObject $workflowParams -Name 'WhatIf')
}

function Initialize-NovaPesterArtifactDirectory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if (Test-Path -LiteralPath $WorkflowContext.TestResultDirectory) {
        return
    }

    $null = New-Item -ItemType Directory -Path $WorkflowContext.TestResultDirectory -Force
}

function Invoke-NovaPesterWithSuppressedProgress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Configuration,
        [Parameter(Mandatory)][pscustomobject]$ProgressContext,
        [string]$ProjectRoot
    )

    $moduleSpecification = Get-NovaPropertyValue -InputObject $Configuration -Name 'PesterModuleSpecification'
    $execution = Get-NovaPesterExecution -Configuration $Configuration -ModuleSpecification $moduleSpecification -ProjectRoot $ProjectRoot
    try {
        return Receive-NovaPesterExecutionWithProgress -Execution $execution -ProgressContext $ProgressContext
    } finally {
        Complete-NovaPesterExecution -Execution $execution
    }
}

function Receive-NovaPesterExecutionWithProgress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][pscustomobject]$ProgressContext
    )

    $heartbeatMilliseconds = Get-NovaPesterHeartbeatInterval -ProgressContext $ProgressContext
    Write-NovaTestWorkflowPesterProgress -Execution $Execution -ProgressContext $ProgressContext
    while (-not (Wait-NovaPesterExecution -Execution $Execution -TimeoutMilliseconds $heartbeatMilliseconds)) {
        Write-NovaPesterExecutionUpdate -Execution $Execution -ProgressContext $ProgressContext
    }

    Write-NovaPesterExecutionUpdate -Execution $Execution -ProgressContext $ProgressContext
    return Receive-NovaPesterExecutionResult -Execution $Execution
}

function Write-NovaPesterExecutionUpdate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][pscustomobject]$ProgressContext
    )

    Write-NovaPesterExecutionOutput -Execution $Execution
    Write-NovaTestWorkflowPesterProgress -Execution $Execution -ProgressContext $ProgressContext
}

function Write-NovaTestWorkflowPesterProgress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][pscustomobject]$ProgressContext
    )

    $state = Get-NovaTestWorkflowPesterProgressState -Execution $Execution -ProgressContext $ProgressContext
    if (($Execution.LastProgressStatus -eq $state.Status) -and ($Execution.LastProgressPercentComplete -eq $state.PercentComplete)) {
        return
    }

    Write-Progress -Activity (Get-NovaPropertyValue -InputObject $ProgressContext -Name 'Activity') -Status $state.Status -PercentComplete $state.PercentComplete
    $Execution.LastProgressStatus = $state.Status
    $Execution.LastProgressPercentComplete = $state.PercentComplete
}
