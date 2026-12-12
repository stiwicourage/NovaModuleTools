function Get-NovaCoverageTargetAssertionScriptBlock {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $coverageTargetAssertion = Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'CoverageTargetAssertion'
    $coverageTargetAssertionScriptBlock = Get-NovaPropertyValue -InputObject $coverageTargetAssertion -Name 'ScriptBlock'
    if ($null -ne $coverageTargetAssertionScriptBlock) {
        return $coverageTargetAssertionScriptBlock
    }

    $coveragePercentTarget = Get-NovaConfiguredCoveragePercentTarget -WorkflowContext $WorkflowContext
    $targetObject = Get-NovaCoverageTargetObject -WorkflowContext $WorkflowContext
    return Get-NovaDefaultCoverageTargetAssertionScriptBlock -CoveragePercentTarget $coveragePercentTarget -TargetObject $targetObject -CommandName (Get-NovaTestWorkflowCommandName -WorkflowContext $WorkflowContext)
}

function Get-NovaCoverageTargetObject {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.PSObject.Properties.Name -contains 'TestResultPath') {
        return $WorkflowContext.TestResultPath
    }

    return 'CodeCoverage'
}

function Get-NovaDefaultCoverageTargetAssertionScriptBlock {
    [CmdletBinding()]
    param(
        [AllowNull()][Nullable[double]]$CoveragePercentTarget,
        [Parameter(Mandatory)][string]$TargetObject,
        [Parameter(Mandatory)][string]$CommandName
    )

    $settings = @{} + $PSBoundParameters
    $assertionFunction = (Get-Command -Name Assert-NovaCoverageTarget -CommandType Function -ErrorAction Stop).ScriptBlock

    return {
        param($WorkflowContext, $TestResult)

        $WorkflowContext | Out-Null
        & $assertionFunction -TestResult $TestResult @settings
    }.GetNewClosure()
}

function Assert-NovaCoverageTarget {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$TestResult,
        [AllowNull()][Nullable[double]]$CoveragePercentTarget,
        [Parameter(Mandatory)][string]$TargetObject,
        [Parameter(Mandatory)][string]$CommandName
    )

    if ($null -eq $CoveragePercentTarget) { return }

    $coveragePercent = Get-NovaTestResultCoveragePercent -TestResult $TestResult
    $failure = Get-NovaCoverageTargetFailure -CoveragePercent $coveragePercent -CoveragePercentTarget $CoveragePercentTarget -TargetObject $TargetObject -CommandName $CommandName
    if ($null -ne $failure) { throw $failure }
}

function Get-NovaCoverageTargetFailure {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$CoveragePercent,
        [Parameter(Mandatory)][double]$CoveragePercentTarget,
        [Parameter(Mandatory)][string]$TargetObject,
        [Parameter(Mandatory)][string]$CommandName
    )

    $target = Format-NovaCoveragePercentValue -Value $CoveragePercentTarget
    if ($null -eq $CoveragePercent) {
        return Get-NovaCoverageMissingErrorRecord -Target $target -TargetObject $TargetObject
    }

    if ($CoveragePercent -ge $CoveragePercentTarget) { return $null }

    return Get-NovaCoverageNotMetErrorRecord -CoveragePercent $CoveragePercent -Target $target -TargetObject $TargetObject -CommandName $CommandName
}

function Get-NovaCoverageMissingErrorRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Target,
        [Parameter(Mandatory)][string]$TargetObject
    )

    $message = "Code coverage target $Target% is configured, but the Pester result did not include a coverage percentage. Review the coverage settings in project.json and the test result file at $TargetObject."
    return Get-NovaCoverageErrorRecord -Exception ([System.IO.InvalidDataException]::new($message)) -ErrorId 'Nova.Workflow.CodeCoveragePercentMissing' -Category InvalidData -TargetObject $TargetObject
}

function Get-NovaCoverageNotMetErrorRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][double]$CoveragePercent,
        [Parameter(Mandatory)][string]$Target,
        [Parameter(Mandatory)][string]$TargetObject,
        [Parameter(Mandatory)][string]$CommandName
    )

    $message = "Code coverage $( Format-NovaCoveragePercentValue -Value $CoveragePercent )% did not meet the configured target $Target%. Review the failing tests or coverage settings, then rerun $CommandName."
    return Get-NovaCoverageErrorRecord -Exception ([System.InvalidOperationException]::new($message)) -ErrorId 'Nova.Workflow.CodeCoverageTargetNotMet' -Category InvalidOperation -TargetObject $TargetObject
}

function Get-NovaCoverageErrorRecord {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ErrorRecord])]
    param(
        [Parameter(Mandatory)][System.Exception]$Exception,
        [Parameter(Mandatory)][string]$ErrorId,
        [Parameter(Mandatory)][System.Management.Automation.ErrorCategory]$Category,
        [Parameter(Mandatory)][string]$TargetObject
    )

    return [System.Management.Automation.ErrorRecord]::new($Exception, $ErrorId, $Category, $TargetObject)
}
