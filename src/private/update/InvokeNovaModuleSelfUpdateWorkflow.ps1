function Get-NovaModuleSelfUpdateFailureMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$FailureDetail,
        [string]$Scope
    )

    return @(
        "NovaModuleTools self-update failed: $FailureDetail"
        'Confirm that the PowerShell Gallery is reachable and that this session can update installed modules, then rerun the self-update command.'
        if ($Scope -ceq 'AllUsers') {
            'NovaModuleTools is installed for all users. Rerun Update-NovaModuleTool from an elevated PowerShell session (Run as Administrator on Windows, sudo pwsh on Linux or macOS).'
        }
    ) -join [Environment]::NewLine
}

function Invoke-NovaModuleSelfUpdateOrStop {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [Parameter(Mandatory)][object]$UpdatePlan
    )

    try {
        $null = Install-NovaPSModuleUpdate -UpdatePlan $UpdatePlan
    } catch {
        $message = Get-NovaModuleSelfUpdateFailureMessage -FailureDetail $_.Exception.Message -Scope $Plan.Scope
        Stop-NovaOperation -Message $message -ErrorId 'Nova.Dependency.ModuleSelfUpdateFailed' -Category InvalidOperation -TargetObject $Plan.ModuleName
    }
}

function Complete-NovaModuleSelfUpdateResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan,
        [AllowNull()][string]$ReleaseNotesUri
    )

    if ($Plan.PSObject.Properties.Name -contains 'ReleaseNotesUri') {
        $Plan.ReleaseNotesUri = $ReleaseNotesUri
        return $Plan
    }

    $Plan | Add-Member -NotePropertyName 'ReleaseNotesUri' -NotePropertyValue $ReleaseNotesUri
    return $Plan
}

function Invoke-NovaModuleSelfUpdateWorkflow {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [switch]$ShouldRun)

    $skipExecution = Test-NovaModuleSelfUpdateWorkflowShouldSkipExecution -WorkflowContext $WorkflowContext -ShouldRun:$ShouldRun
    $result = $skipExecution ? (Complete-NovaModuleSelfUpdateResult -Plan $WorkflowContext.Plan -ReleaseNotesUri $null) : (Invoke-NovaModuleSelfUpdateExecution -WorkflowContext $WorkflowContext)
    Write-NovaModuleSelfUpdateWorkflowResult -Result $result -WorkflowContext $WorkflowContext
    return $result
}

function Invoke-NovaModuleSelfUpdateExecution {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $progressActivity = 'Updating NovaModuleTools'
    try {
        Invoke-NovaModuleSelfUpdateWorkflowStep -Activity $progressActivity -Status (Get-NovaModuleSelfUpdateWorkflowUpdateStatus -WorkflowContext $WorkflowContext) -PercentComplete 80 -Action {Invoke-NovaModuleSelfUpdateOrStop -Plan $WorkflowContext.Plan -UpdatePlan $WorkflowContext.UpdatePlan}
        $WorkflowContext.Plan.Updated = $true
        $releaseNotesUri = Invoke-NovaModuleSelfUpdateWorkflowStep -Activity $progressActivity -Status 'Reading release notes from the updated module' -PercentComplete 95 -Action {Get-NovaModuleReleaseNotesUri}
        return Complete-NovaModuleSelfUpdateResult -Plan $WorkflowContext.Plan -ReleaseNotesUri $releaseNotesUri
    } finally {
        Write-Progress -Activity $progressActivity -Completed
    }
}

function Test-NovaModuleSelfUpdateWorkflowShouldSkipExecution {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun
    )

    return (-not $WorkflowContext.Plan.UpdateAvailable) -or (-not $ShouldRun)
}

function Invoke-NovaModuleSelfUpdateWorkflowStep {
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

function Get-NovaModuleSelfUpdateWorkflowResultLine {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)][pscustomobject]$Result, [switch]$WhatIfEnabled)

    $detailLines = @("Current version: $( $Result.CurrentVersion )", (Get-NovaModuleSelfUpdateWorkflowTargetVersionLine -Result $Result), (Get-NovaModuleSelfUpdateWorkflowRepositoryLine -Result $Result))
    return @($detailLines | Where-Object {-not [string]::IsNullOrWhiteSpace($_)}) + @(Get-NovaModuleSelfUpdateWorkflowNextStepLine -Result $Result -WhatIfEnabled:$WhatIfEnabled)
}

function Write-NovaModuleSelfUpdateWorkflowResult {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$Result, [Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $whatIfEnabled = Test-NovaModuleSelfUpdateWorkflowWhatIfEnabled -WorkflowContext $WorkflowContext
    Write-Message (Get-NovaModuleSelfUpdateWorkflowStatusMessage -Result $Result -WhatIfEnabled:$whatIfEnabled) -color (Get-NovaModuleSelfUpdateWorkflowStatusColor -Result $Result)
    foreach ($line in (Get-NovaModuleSelfUpdateWorkflowResultLine -Result $Result -WhatIfEnabled:$whatIfEnabled)) {
        Write-Message $line
    }
}

function Test-NovaModuleSelfUpdateWorkflowWhatIfEnabled {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    return $WorkflowContext.WorkflowParams.ContainsKey('WhatIf') -and $WorkflowContext.WorkflowParams.WhatIf
}

function Get-NovaModuleSelfUpdateWorkflowUpdateStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.Plan.IsPrereleaseTarget) {
        return "Installing prerelease version $( $WorkflowContext.Plan.TargetVersion )"
    }

    return "Installing version $( $WorkflowContext.Plan.TargetVersion )"
}

function Get-NovaModuleSelfUpdateWorkflowStatusMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][pscustomobject]$Result, [switch]$WhatIfEnabled)

    if (-not $Result.UpdateAvailable) {
        return Get-NovaModuleSelfUpdateWorkflowNoUpdateMessage -Result $Result
    }

    $messageByState = @{
        WhatIf = 'Self-update plan ready for NovaModuleTools'
        Cancelled = 'Self-update cancelled for NovaModuleTools.'
        Updated = "Updated NovaModuleTools to version $( $Result.TargetVersion )."
    }
    $state = $WhatIfEnabled ? 'WhatIf' : ($Result.Cancelled ? 'Cancelled' : 'Updated')
    return $messageByState[$state]
}

function Get-NovaModuleSelfUpdateWorkflowNoUpdateMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    if ($Result.RestartRequired) {
        return "NovaModuleTools version $( $Result.LookupCandidateVersion ) is already installed. Restart PowerShell to use it."
    }

    return 'NovaModuleTools is already up to date.'
}

function Get-NovaModuleSelfUpdateWorkflowStatusColor {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    if ($Result.Cancelled) {
        return 'Blue'
    }

    return 'Green'
}

function Get-NovaModuleSelfUpdateWorkflowTargetVersionLine {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    if (-not $Result.UpdateAvailable) {
        return $null
    }

    return "Target version: $( $Result.TargetVersion )"
}

function Get-NovaModuleSelfUpdateWorkflowRepositoryLine {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    if ([string]::IsNullOrWhiteSpace($Result.LookupRepository)) {
        return $null
    }

    return "Repository: $( $Result.LookupRepository )"
}

function Get-NovaModuleSelfUpdateWorkflowNextStepLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$Result, [switch]$WhatIfEnabled)

    if (-not $Result.UpdateAvailable -or $Result.Cancelled) {
        return @()
    }

    $stepLine = $WhatIfEnabled ? "Run Update-NovaModuleTool without -WhatIf when you are ready to install version $( $Result.TargetVersion )." : 'Get-NovaProjectInfo -InstalledNovaVersion'
    return @('Next step:', $stepLine)
}
