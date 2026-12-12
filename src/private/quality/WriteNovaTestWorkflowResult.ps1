function Write-NovaTestWorkflowResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [AllowNull()][object]$TestResult,
        [switch]$WhatIfEnabled
    )

    Write-Message (Get-NovaTestWorkflowStatusMessage -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled) -color Green
    Write-Message "Results file: $( $WorkflowContext.TestResultPath )"
    Write-NovaTestWorkflowCoverageLine -WorkflowContext $WorkflowContext -TestResult $TestResult -WhatIfEnabled:$WhatIfEnabled

    foreach ($line in (Get-NovaTestWorkflowNextStepLine -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled)) {
        Write-Message $line
    }
}

function Write-NovaTestWorkflowCoverageLine {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [AllowNull()][object]$TestResult,
        [switch]$WhatIfEnabled
    )

    $coverageMessage = Get-NovaTestWorkflowCoverageMessage -WorkflowContext $WorkflowContext -TestResult $TestResult -WhatIfEnabled:$WhatIfEnabled
    if (-not [string]::IsNullOrWhiteSpace($coverageMessage)) {
        Write-Message $coverageMessage
    }
}

function Get-NovaTestWorkflowCoverageMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [AllowNull()][object]$TestResult,
        [switch]$WhatIfEnabled
    )

    $coveragePercentTarget = Get-NovaConfiguredCoveragePercentTarget -WorkflowContext $WorkflowContext
    if ($WhatIfEnabled) {
        return Get-NovaTestWorkflowConfiguredCoverageMessage -CoveragePercentTarget $coveragePercentTarget
    }

    return Get-NovaTestWorkflowMeasuredCoverageMessage -TestResult $TestResult -CoveragePercentTarget $coveragePercentTarget
}

function Get-NovaTestWorkflowConfiguredCoverageMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][object]$CoveragePercentTarget
    )

    if ($null -eq $CoveragePercentTarget) {
        return $null
    }

    return "Configured coverage target: $( Format-NovaCoveragePercentValue -Value ([double]$CoveragePercentTarget) )%"
}

function Get-NovaTestWorkflowMeasuredCoverageMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][object]$TestResult,
        [AllowNull()][object]$CoveragePercentTarget
    )

    $coveragePercent = Get-NovaTestResultCoveragePercent -TestResult $TestResult
    if ($null -eq $coveragePercent) {
        return $null
    }

    return "Measured code coverage: $( Format-NovaCoveragePercentValue -Value $coveragePercent )%$( Get-NovaCoverageTargetSuffix -CoveragePercentTarget $CoveragePercentTarget )"
}

function Get-NovaCoverageTargetSuffix {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][object]$CoveragePercentTarget
    )

    if ($null -eq $CoveragePercentTarget) {
        return ''
    }

    return " (target: $( Format-NovaCoveragePercentValue -Value ([double]$CoveragePercentTarget) )%)"
}

function Get-NovaTestWorkflowNextStepLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        $commandName = Get-NovaTestWorkflowCommandName -WorkflowContext $WorkflowContext
        return @('Next step:', "Run $commandName without -WhatIf when you are ready to execute the test workflow.")
    }

    return @('Next step:', 'Publish-NovaModule -Local')
}

function Get-NovaTestWorkflowStatusMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        return "Test plan ready for $( $WorkflowContext.ProjectInfo.ProjectName )"
    }

    return "Pester tests passed for $( $WorkflowContext.ProjectInfo.ProjectName )"
}
