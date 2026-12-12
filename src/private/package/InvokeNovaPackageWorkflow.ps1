function Invoke-NovaPackageWorkflow {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [switch]$ShouldRun)

    $artifacts = Invoke-NovaPackageWorkflowProgress -WorkflowContext $WorkflowContext -ShouldRun:$ShouldRun
    if (-not $ShouldRun) {
        if (Test-NovaPackageWorkflowWhatIfEnabled -WorkflowContext $WorkflowContext) {
            Write-NovaPackageWorkflowResult -WorkflowContext $WorkflowContext -WhatIfEnabled
        }

        return
    }

    Write-NovaPackageWorkflowResult -WorkflowContext $WorkflowContext -Artifacts $artifacts
    return $artifacts
}

function Invoke-NovaPackageWorkflowProgress {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [switch]$ShouldRun)

    $progressActivity = 'Creating Nova package artifacts'
    try {
        Invoke-NovaPackageWorkflowStep -Activity $progressActivity -Status (Get-NovaPackageValidationStatus -WorkflowContext $WorkflowContext) -PercentComplete 30 -Action {
            Invoke-NovaBuildValidation -WorkflowContext $WorkflowContext
        }

        return $ShouldRun ? (Invoke-NovaPackageWorkflowStep -Activity $progressActivity -Status 'Creating package artifacts' -PercentComplete 85 -Action {Invoke-NovaPackageArtifactCreation -WorkflowContext $WorkflowContext}) : $null
    } finally {
        Write-Progress -Activity $progressActivity -Completed
    }
}

function Invoke-NovaPackageWorkflowStep {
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

function Test-NovaPackageWorkflowWhatIfEnabled {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    return ($WorkflowContext.WorkflowParams.ContainsKey('WhatIf') -and $WorkflowContext.WorkflowParams.WhatIf)
}

function Get-NovaPackageValidationStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.SkipTestsRequested) {
        return 'Building package input with tests skipped'
    }

    return 'Building and testing package input'
}

function Write-NovaPackageWorkflowResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [AllowNull()][AllowEmptyCollection()][object[]]$Artifacts = @(),
        [switch]$WhatIfEnabled
    )

    $resolvedArtifacts = @($Artifacts)
    $statusMessage = Get-NovaPackageWorkflowStatusMessage -WorkflowContext $WorkflowContext -ArtifactCount $resolvedArtifacts.Count -WhatIfEnabled:$WhatIfEnabled
    Write-Message $statusMessage -color Green
    Write-Message "Package target: $( Get-NovaPackageWorkflowResultTarget -WorkflowContext $WorkflowContext -Artifacts $resolvedArtifacts -WhatIfEnabled:$WhatIfEnabled )"

    foreach ($line in (Get-NovaPackageWorkflowNextStepLine -WhatIfEnabled:$WhatIfEnabled)) {
        Write-Message $line
    }
}

function Get-NovaPackageWorkflowStatusMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [Parameter(Mandatory)][int]$ArtifactCount, [switch]$WhatIfEnabled)

    $projectName = $WorkflowContext.ProjectInfo.ProjectName
    $artifactText = $ArtifactCount -eq 1 ? '1 package artifact' : "$ArtifactCount package artifacts"
    return $WhatIfEnabled ? "Package plan ready for $projectName" : "Created $artifactText for $projectName"
}

function Get-NovaPackageWorkflowResultTarget {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Artifacts, [switch]$WhatIfEnabled)

    $resolvedOutputDirectories = $WhatIfEnabled ? @() : @($Artifacts | ForEach-Object OutputDirectory | Sort-Object -Unique)
    return $resolvedOutputDirectories.Count -eq 0 ? $WorkflowContext.Target : ($resolvedOutputDirectories -join ', ')
}

function Get-NovaPackageWorkflowNextStepLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([switch]$WhatIfEnabled)

    $stepLine = $WhatIfEnabled ? 'Run New-NovaModulePackage without -WhatIf when you are ready to create the package artifacts.' : 'Deploy-NovaPackage'
    return @('Next step:', $stepLine)
}
