function Test-NovaPublishWorkflowShouldImportLocalModule {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun
    )

    return $ShouldRun -and $null -ne $WorkflowContext.LocalPublishActivation
}

function Test-NovaPublishWorkflowWhatIfEnabled {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    return $WorkflowContext.WorkflowParams.ContainsKey('WhatIf') -and $WorkflowContext.WorkflowParams.WhatIf
}

function Invoke-NovaPublishWorkflowCiRestore {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun,
        [switch]$ContinuousIntegrationRequested,
        [scriptblock]$ImportBuiltModuleForCiAction = ${function:Import-NovaBuiltModuleForCi}
    )

    if ($ShouldRun -and $ContinuousIntegrationRequested) {
        $null = & $ImportBuiltModuleForCiAction -ProjectInfo $WorkflowContext.ProjectInfo
    }
}

function Invoke-NovaPublishWorkflowStep {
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

function Get-NovaPublishWorkflowProgressActivity {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return 'Running Nova publish workflow'
}

function Test-NovaPublishWorkflowContinuousIntegrationRequested {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    return ($WorkflowContext.PSObject.Properties.Name -contains 'ContinuousIntegrationRequested') -and $WorkflowContext.ContinuousIntegrationRequested
}

function Invoke-NovaPublishWorkflowValidationStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $status = Get-NovaPublishWorkflowValidationStatus -WorkflowContext $WorkflowContext
    Invoke-NovaPublishWorkflowStep -Activity (Get-NovaPublishWorkflowProgressActivity) -Status $status -PercentComplete 35 -Action {
        Invoke-NovaBuildValidation -WorkflowContext $WorkflowContext
    }
}

function Invoke-NovaPublishWorkflowPublishStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $publishParams = $WorkflowContext.PublishParams
    $whatIfEnabled = Test-NovaPublishWorkflowWhatIfEnabled -WorkflowContext $WorkflowContext
    $status = Get-NovaPublishWorkflowPublishStatus -WorkflowContext $WorkflowContext -WhatIfEnabled:$whatIfEnabled
    Invoke-NovaPublishWorkflowStep -Activity (Get-NovaPublishWorkflowProgressActivity) -Status $status -PercentComplete 75 -Action {
        & $WorkflowContext.PublishInvocation.Action @publishParams
    }
}

function Invoke-NovaPublishWorkflowLocalImportStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$State
    )

    $context = $WorkflowContext
    $manifestPath = Get-NovaPublishedLocalManifestPath -PublishInvocation $context.PublishInvocation
    $context.LocalPublishActivation.ManifestPath = $manifestPath
    $State.ResolvedResult.LocalManifestPath = $manifestPath
    Write-Progress -Activity (Get-NovaPublishWorkflowProgressActivity) -Status 'Importing the published local module' -PercentComplete 90
    Add-NovaPublishWorkflowLocalSwapAction -WorkflowContext $context -State $State -ManifestPath $manifestPath
    Write-Verbose "Module copy to local path will be imported from $manifestPath"
}

function Add-NovaPublishWorkflowLocalSwapAction
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$State,
        [Parameter(Mandatory)][string]$ManifestPath
    )

    $projectName = $WorkflowContext.PublishInvocation.Parameters.ProjectInfo.ProjectName
    $importAction = $WorkflowContext.LocalPublishActivation.ImportAction
    $manifestPath = $ManifestPath
    $State.ModuleSwapActions.Add({ $null = & $importAction -ProjectName $projectName -ManifestPath $manifestPath }.GetNewClosure())
    $State.ImportedLocalModule = $true
}

function Invoke-NovaPublishWorkflowBuiltModuleRefreshStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$State
    )

    $restoreAction = Get-NovaBuiltModuleCiRestoreAction -ProjectInfo $WorkflowContext.ProjectInfo
    Write-Progress -Activity (Get-NovaPublishWorkflowProgressActivity) -Status 'Refreshing the current session with the built module' -PercentComplete 98
    $State.ModuleSwapActions.Add({ $null = & $restoreAction }.GetNewClosure())
    $State.RestoredBuiltModule = $true
}

function Invoke-NovaPublishWorkflowFollowUpPhase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$State
    )

    if (Test-NovaPublishWorkflowShouldImportLocalModule -WorkflowContext $WorkflowContext -ShouldRun:$State.ShouldRun) {
        Invoke-NovaPublishWorkflowLocalImportStep -WorkflowContext $WorkflowContext -State $State
    }
    if ($State.ShouldRun -and (Test-NovaPublishWorkflowContinuousIntegrationRequested -WorkflowContext $WorkflowContext)) {
        Invoke-NovaPublishWorkflowBuiltModuleRefreshStep -WorkflowContext $WorkflowContext -State $State
    }
}

function Invoke-NovaPublishWorkflowSequence {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$State
    )

    $progressActivity = Get-NovaPublishWorkflowProgressActivity
    try {
        Invoke-NovaPublishWorkflowValidationStep -WorkflowContext $WorkflowContext
        Invoke-NovaPublishWorkflowPublishStep -WorkflowContext $WorkflowContext
        Invoke-NovaPublishWorkflowFollowUpPhase -WorkflowContext $WorkflowContext -State $State
    } finally {
        Write-Progress -Activity $progressActivity -Completed
    }
}

function Get-NovaPublishWorkflowState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun
    )

    $whatIfEnabled = Test-NovaPublishWorkflowWhatIfEnabled -WorkflowContext $WorkflowContext
    return [pscustomobject]@{
        ShouldRun = [bool]$ShouldRun
        ResolvedResult = Get-NovaPublishWorkflowResolvedResult -WorkflowContext $WorkflowContext -WhatIfEnabled:$whatIfEnabled
        ImportedLocalModule = $false
        RestoredBuiltModule = $false
        ModuleSwapActions = [System.Collections.Generic.List[scriptblock]]::new()
    }
}

function Invoke-NovaPublishWorkflow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun
    )

    $state = Get-NovaPublishWorkflowState -WorkflowContext $WorkflowContext -ShouldRun:$ShouldRun
    $messageWriter = (Get-Command -Name Write-Message -CommandType Function -ErrorAction Stop).ScriptBlock
    $resultWriter = (Get-Command -Name Write-NovaPublishWorkflowResolvedResult -CommandType Function -ErrorAction Stop).ScriptBlock
    Invoke-NovaPublishWorkflowSequence -WorkflowContext $WorkflowContext -State $state
    $optionalLines = @(Get-NovaPublishWorkflowOptionalMessageLine -Result $state.ResolvedResult -ImportedLocalModule:$state.ImportedLocalModule -RestoredBuiltModule:$state.RestoredBuiltModule)
    Invoke-NovaPublishWorkflowModuleSwap -SwapAction $state.ModuleSwapActions
    & $resultWriter -Result $state.ResolvedResult -MessageWriter $messageWriter -OptionalLine $optionalLines
}

function Invoke-NovaPublishWorkflowModuleSwap
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[scriptblock]]$SwapAction
    )

    # Replacing the module session removes this module's private functions, so it must be the last thing that runs by name.
    foreach ($action in $SwapAction)
    {
        & $action
    }
}

function Get-NovaPublishWorkflowValidationStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.SkipTestsRequested) {
        return 'Building publish output with tests skipped'
    }

    return 'Building and testing publish output'
}

function Get-NovaPublishWorkflowTargetDescription {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.PublishInvocation.IsLocal) {
        return 'the local module path'
    }

    return "repository $( $WorkflowContext.PublishInvocation.Target )"
}

function Get-NovaPublishWorkflowPublishStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    $targetDescription = Get-NovaPublishWorkflowTargetDescription -WorkflowContext $WorkflowContext
    if ($WhatIfEnabled) {
        return "Previewing publish to $targetDescription"
    }

    return "Publishing to $targetDescription"
}

function Get-NovaPublishWorkflowStatusMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        return "Publish plan ready for $( $WorkflowContext.ProjectInfo.ProjectName )"
    }

    return "Published Nova module: $( $WorkflowContext.ProjectInfo.ProjectName )"
}

function Get-NovaPublishWorkflowNextStepCommand {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    if ($WhatIfEnabled) {
        return 'Run Publish-NovaModule without -WhatIf when you are ready to publish the module.'
    }

    if ($WorkflowContext.PublishInvocation.IsLocal) {
        return 'Get-NovaProjectInfo -Installed'
    }

    return "Find-Module $( $WorkflowContext.ProjectInfo.ProjectName ) -Repository $( $WorkflowContext.PublishInvocation.Target )"
}

function Get-NovaPublishWorkflowNextStepLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    return @(
        'Next step:'
        Get-NovaPublishWorkflowNextStepCommand -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled
    )
}
