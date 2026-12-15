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
        [Parameter(Mandatory)][pscustomobject]$ResolvedResult
    )

    $context = $WorkflowContext
    $result = $ResolvedResult
    Invoke-NovaPublishWorkflowStep -Activity (Get-NovaPublishWorkflowProgressActivity) -Status 'Importing the published local module' -PercentComplete 90 -Action {
        $context.LocalPublishActivation.ManifestPath = Get-NovaPublishedLocalManifestPath -PublishInvocation $context.PublishInvocation
        $result.LocalManifestPath = $context.LocalPublishActivation.ManifestPath
        $null = & $context.LocalPublishActivation.ImportAction -ProjectName $context.PublishInvocation.Parameters.ProjectInfo.ProjectName -ManifestPath $context.LocalPublishActivation.ManifestPath
    }
    Write-Verbose "Module copy to local path complete and imported from $( $WorkflowContext.LocalPublishActivation.ManifestPath )"
}

function Invoke-NovaPublishWorkflowBuiltModuleRefreshStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $projectInfo = $WorkflowContext.ProjectInfo
    Invoke-NovaPublishWorkflowStep -Activity (Get-NovaPublishWorkflowProgressActivity) -Status 'Refreshing the current session with the built module' -PercentComplete 98 -Action {
        $null = Import-NovaBuiltModuleForCi -ProjectInfo $projectInfo
    }
}

function Invoke-NovaPublishWorkflowFollowUpPhase {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][pscustomobject]$State
    )

    if (Test-NovaPublishWorkflowShouldImportLocalModule -WorkflowContext $WorkflowContext -ShouldRun:$State.ShouldRun) {
        Invoke-NovaPublishWorkflowLocalImportStep -WorkflowContext $WorkflowContext -ResolvedResult $State.ResolvedResult
        $State.ImportedLocalModule = $true
    }
    if ($State.ShouldRun -and (Test-NovaPublishWorkflowContinuousIntegrationRequested -WorkflowContext $WorkflowContext)) {
        Invoke-NovaPublishWorkflowBuiltModuleRefreshStep -WorkflowContext $WorkflowContext
        $State.RestoredBuiltModule = $true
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
    & $resultWriter -Result $state.ResolvedResult -MessageWriter $messageWriter -ImportedLocalModule:$state.ImportedLocalModule -RestoredBuiltModule:$state.RestoredBuiltModule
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
