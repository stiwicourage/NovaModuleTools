function Get-NovaReleaseNestedWorkflowParameterMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [hashtable]$WorkflowParams = @{},
        [switch]$ContinuousIntegrationRequested
    )

    $nestedWorkflowParams = $WorkflowParams.Clone()
    if ($ContinuousIntegrationRequested) {
        $nestedWorkflowParams.ContinuousIntegration = $true
    }

    return $nestedWorkflowParams
}

function Get-NovaReleaseBuildWorkflowParameterMap {
    [CmdletBinding()]
    param(
        [hashtable]$WorkflowParams = @{},
        [switch]$OverrideWarningRequested
    )

    return Get-NovaBuildCommandParameterMap -WorkflowParams $WorkflowParams -OverrideWarningRequested:$OverrideWarningRequested
}

function Test-NovaReleaseWorkflowShouldRestoreBuiltModule {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [hashtable]$WorkflowParams = @{},
        [switch]$ContinuousIntegrationRequested
    )

    return $ContinuousIntegrationRequested -and -not ($WorkflowParams.ContainsKey('WhatIf') -and $WorkflowParams.WhatIf)
}

function Get-NovaReleaseWorkflowFlag {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Name
    )

    return ($WorkflowContext.PSObject.Properties.Name -contains $Name) -and [bool]$WorkflowContext.$Name
}

function Get-NovaReleaseWorkflowParameterSet {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ContinuousIntegrationRequested
    )

    $workflowParams = $WorkflowContext.WorkflowParams
    $ciParams = Get-NovaReleaseNestedWorkflowParameterMap -WorkflowParams $workflowParams -ContinuousIntegrationRequested:$ContinuousIntegrationRequested

    return @{
        CiParams = $ciParams
        # Nested builds must not refresh the session themselves: replacing the module mid-release would remove the helpers the rest of the workflow calls by name.
        BuildParams = Get-NovaReleaseWorkflowStageParameterMap -WorkflowContext $WorkflowContext -WorkflowParams $workflowParams
        TestParams = Get-NovaReleaseWorkflowStageParameterMap -WorkflowContext $WorkflowContext -WorkflowParams $workflowParams
    }
}

function Get-NovaReleaseWorkflowStageParameterMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][hashtable]$WorkflowParams
    )

    $overrideWarning = Get-NovaReleaseWorkflowFlag -WorkflowContext $WorkflowContext -Name OverrideWarningRequested
    return Get-NovaReleaseBuildWorkflowParameterMap -WorkflowParams $WorkflowParams -OverrideWarningRequested:$overrideWarning
}

function Get-NovaReleaseWorkflowPlan {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $ci = Get-NovaReleaseWorkflowFlag -WorkflowContext $WorkflowContext -Name ContinuousIntegrationRequested
    $plan = Get-NovaReleaseWorkflowParameterSet -WorkflowContext $WorkflowContext -ContinuousIntegrationRequested:$ci
    $plan.SkipTestsRequested = Get-NovaReleaseWorkflowFlag -WorkflowContext $WorkflowContext -Name SkipTestsRequested
    $plan.ShouldRestoreBuiltModule = Test-NovaReleaseWorkflowShouldRestoreBuiltModule -WorkflowParams $WorkflowContext.WorkflowParams -ContinuousIntegrationRequested:$ci
    $plan.WhatIfEnabled = Test-NovaReleaseWorkflowWhatIfEnabled -WorkflowParams $WorkflowContext.WorkflowParams

    return [pscustomobject]$plan
}

function Invoke-NovaReleaseTestStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    $testParams = $Plan.TestParams
    Invoke-NovaReleaseWorkflowStep -Activity $Activity -Status 'Running pre-release tests' -PercentComplete 35 -Action {
        Invoke-NovaTest @testParams
        Test-NovaBuild @testParams
    }
}

function Invoke-NovaReleasePreparePhase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    $buildParams = $Plan.BuildParams
    Invoke-NovaReleaseWorkflowStep -Activity $Activity -Status 'Building the current project state' -PercentComplete 15 -Action {
        Invoke-NovaBuild @buildParams
    }

    if (-not $Plan.SkipTestsRequested) {
        Invoke-NovaReleaseTestStep -Plan $Plan -Activity $Activity
    }
}

function Invoke-NovaReleasePublishStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    $publishParams = $WorkflowContext.PublishParams
    $status = Get-NovaReleasePublishStepStatus -WorkflowContext $WorkflowContext -WhatIfEnabled:$Plan.WhatIfEnabled
    Invoke-NovaReleaseWorkflowStep -Activity $Activity -Status $status -PercentComplete 90 -Action {
        & $WorkflowContext.PublishInvocation.Action @publishParams
    }
}

function Invoke-NovaReleasePublishPhase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    $buildParams = $Plan.BuildParams
    Invoke-NovaReleaseWorkflowStep -Activity $Activity -Status 'Rebuilding release output' -PercentComplete 75 -Action {
        Invoke-NovaBuild @buildParams
    }

    Invoke-NovaReleasePublishStep -WorkflowContext $WorkflowContext -Plan $Plan -Activity $Activity
    Write-NovaReleaseRefreshProgress -Plan $Plan -Activity $Activity
}

function Write-NovaReleaseRefreshProgress
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    if ($Plan.ShouldRestoreBuiltModule)
    {
        Write-Progress -Activity $Activity -Status 'Refreshing the current session with the built module' -PercentComplete 98
    }
}

function Get-NovaReleaseWorkflowRestoreAction
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$Plan
    )

    if (-not $Plan.ShouldRestoreBuiltModule) {
        return $null
    }

    return Get-NovaBuiltModuleCiRestoreAction -ProjectInfo $WorkflowContext.ProjectInfo
}

function Invoke-NovaReleaseVersionStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    $versionParams = $Plan.CiParams
    $status = Get-NovaReleaseVersionStepStatus -WhatIfEnabled:$Plan.WhatIfEnabled
    Invoke-NovaReleaseWorkflowStep -Activity $Activity -Status $status -PercentComplete 55 -Action {
        Invoke-NovaReleaseVersionUpdate -VersionParams $versionParams
    }
}

function Invoke-NovaReleaseMainPhase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    Invoke-NovaReleasePreparePhase -Plan $Plan -Activity $Activity
    $versionResult = Invoke-NovaReleaseVersionStep -Plan $Plan -Activity $Activity
    Invoke-NovaReleasePublishPhase -WorkflowContext $WorkflowContext -Plan $Plan -Activity $Activity
    return $versionResult
}

function Invoke-NovaReleaseSequence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][string]$Activity
    )

    try {
        return Invoke-NovaReleaseMainPhase -WorkflowContext $WorkflowContext -Plan $Plan -Activity $Activity
    } finally {
        Write-Progress -Activity $Activity -Completed
    }
}

function Get-NovaReleaseWorkflowFunctionScript {
    [CmdletBinding()]
    [OutputType([scriptblock])]
    param(
        [Parameter(Mandatory)][string]$Name
    )

    return (Get-Command -Name $Name -CommandType Function -ErrorAction Stop).ScriptBlock
}

function Invoke-NovaReleaseWorkflow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $plan = Get-NovaReleaseWorkflowPlan -WorkflowContext $WorkflowContext
    $progressActivity = 'Running Nova release workflow'
    $resolvedResult = Get-NovaReleaseWorkflowResolvedResult -WorkflowContext $WorkflowContext -WhatIfEnabled:$plan.WhatIfEnabled
    $messageWriter = Get-NovaReleaseWorkflowFunctionScript -Name Write-Message
    $resultWriter = Get-NovaReleaseWorkflowFunctionScript -Name Write-NovaReleaseWorkflowResolvedResult

    $versionResult = Invoke-NovaReleaseSequence -WorkflowContext $WorkflowContext -Plan $plan -Activity $progressActivity
    $output = Get-NovaReleaseWorkflowOutput -Result $resolvedResult -VersionResult $versionResult -ShouldRestoreBuiltModule:$plan.ShouldRestoreBuiltModule
    Complete-NovaReleaseWorkflowOutput -RestoreAction (Get-NovaReleaseWorkflowRestoreAction -WorkflowContext $WorkflowContext -Plan $plan) -ResultWriter $resultWriter -Output $output -MessageWriter $messageWriter
    return $versionResult
}

function Complete-NovaReleaseWorkflowOutput
{
    [CmdletBinding()]
    param(
        [AllowNull()][scriptblock]$RestoreAction,
        [Parameter(Mandatory)][scriptblock]$ResultWriter,
        [Parameter(Mandatory)][pscustomobject]$Output,
        [Parameter(Mandatory)][scriptblock]$MessageWriter
    )

    # Replacing the module session removes private helpers, so it must be the last by-name step.
    if ($null -ne $RestoreAction)
    {
        $null = & $RestoreAction
    }
    & $ResultWriter -Output $Output -MessageWriter $MessageWriter
}

function Invoke-NovaReleaseWorkflowStep {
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

function Test-NovaReleaseWorkflowWhatIfEnabled {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [hashtable]$WorkflowParams = @{}
    )

    return $WorkflowParams.ContainsKey('WhatIf') -and $WorkflowParams.WhatIf
}

function Get-NovaReleaseVersionStepStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        return 'Planning the next release version'
    }

    return 'Updating the project version'
}

function Get-NovaReleasePublishStepStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    $targetDescription = if ($WorkflowContext.PublishInvocation.IsLocal) {
        'the local module path'
    } else {
        "repository $( $WorkflowContext.PublishInvocation.Target )"
    }

    $verb = if ($WhatIfEnabled) { 'Previewing publish to' } else { 'Publishing release to' }
    return "$verb $targetDescription"
}

function Get-NovaReleaseWorkflowStatusMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [AllowNull()][string]$Version,
        [switch]$WhatIfEnabled
    )

    $prefix, $separator = if ($WhatIfEnabled) { 'Release plan ready for', ' -> ' } else { 'Released Nova module:', ' ' }
    if ([string]::IsNullOrWhiteSpace($Version)) {
        return "$prefix $( $ProjectInfo.ProjectName )"
    }

    return "$prefix $( $ProjectInfo.ProjectName )$separator$Version"
}

function Get-NovaReleaseWorkflowNextStepLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        return @('Next step:', 'Run Invoke-NovaRelease without -WhatIf when you are ready to apply the release.')
    }

    $flag = if ($WorkflowContext.PublishInvocation.IsLocal) { '-Installed' } else { '-Version' }
    return @('Next step:', "Get-NovaProjectInfo $flag")
}
