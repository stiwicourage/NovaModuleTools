function Get-NovaAgenticCopilotScaffoldWarningSection {
    [CmdletBinding()]
    [OutputType([string[]])]
    param([Parameter(Mandatory)][string]$Heading, [string[]]$PathList = @())

    return @('', $Heading) + @($PathList | ForEach-Object {"- $_"})
}

function Get-NovaAgenticCopilotScaffoldWarningMessage {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $messageLines = @("Nova will apply the managed Agentic Copilot scaffold in $( $WorkflowContext.ProjectRoot ).")
    $messageLines += Get-NovaAgenticCopilotScaffoldWarningSection -Heading 'These paths will be overwritten:' -PathList $WorkflowContext.ManagedOverwritePathList
    $messageLines += Get-NovaAgenticCopilotScaffoldWarningSection -Heading 'These files will only be created when missing:' -PathList $WorkflowContext.AddOnlyPathList
    return $messageLines -join [Environment]::NewLine
}

function Read-NovaAgenticCopilotScaffoldWarningChoice {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Message,
        [Parameter()][object]$HostUi = $Host.UI
    )

    $choices = [System.Management.Automation.Host.ChoiceDescription[]]@(
        [System.Management.Automation.Host.ChoiceDescription]::new('&Yes', 'Apply the scaffold.'),
        [System.Management.Automation.Host.ChoiceDescription]::new('&No', 'Cancel the operation.')
    )

    return $HostUi.PromptForChoice('Confirm', $Message, $choices, 1)
}

function Confirm-NovaAgenticCopilotScaffoldWarning {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.OverrideWarningRequested) {
        Write-Verbose 'Continuing Agentic Copilot scaffold apply because OverrideWarning was specified.'
        return
    }

    $selection = Read-NovaAgenticCopilotScaffoldWarningChoice -Message (Get-NovaAgenticCopilotScaffoldWarningMessage -WorkflowContext $WorkflowContext)
    if ($selection -eq 0) {
        return
    }

    Stop-NovaOperation -Message "Agentic Copilot scaffold apply cancelled for $( $WorkflowContext.ProjectRoot ). Re-run the command and choose Yes when you are ready to overwrite the managed scaffold paths." -ErrorId 'Nova.Workflow.AgenticCopilotScaffoldCancelled' -Category OperationStopped -TargetObject $WorkflowContext.ProjectRoot
}

function Invoke-NovaAgenticCopilotScaffoldWorkflow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun
    )

    if (-not $ShouldRun) {
        return
    }

    Invoke-NovaAgenticCopilotScaffoldStepList -Activity 'Applying Agentic Copilot scaffold' -WorkflowContext $WorkflowContext
    Write-NovaAgenticCopilotScaffoldResult -WorkflowContext $WorkflowContext
}

function Invoke-NovaAgenticCopilotScaffoldStepList {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Activity, [Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    try {
        foreach ($step in Get-NovaAgenticCopilotScaffoldStepList) {
            Invoke-NovaAgenticCopilotScaffoldStep -Activity $Activity -Step $step -WorkflowContext $WorkflowContext
        }
    } finally {
        Write-Progress -Activity $Activity -Completed
    }
}

function Get-NovaAgenticCopilotScaffoldStepList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        @{Status = 'Confirming overwrite warning'; PercentComplete = 20; Action = {param($Context) Confirm-NovaAgenticCopilotScaffoldWarning -WorkflowContext $Context}}
        @{Status = 'Refreshing managed scaffold files'; PercentComplete = 75; Action = {param($Context) Initialize-NovaModuleAgenticCopilotScaffold -Answer $Context.AnswerSet -ProjectRoot $Context.ProjectRoot -ScaffoldPolicy $Context.ScaffoldPolicy}}
    )
}

function Invoke-NovaAgenticCopilotScaffoldStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Activity,
        [Parameter(Mandatory)][hashtable]$Step,
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    Write-Progress -Activity $Activity -Status $Step.Status -PercentComplete $Step.PercentComplete
    & $Step.Action $WorkflowContext
}

function Write-NovaAgenticCopilotScaffoldResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    Write-Message "Agentic Copilot scaffold applied to $( $WorkflowContext.ProjectInfo.ProjectName )" -color Green
    Write-Message "Project root: $( $WorkflowContext.ProjectRoot )"

    foreach ($line in (Get-NovaAgenticCopilotScaffoldNextStepLine)) {
        Write-Message $line
    }
}

function Get-NovaAgenticCopilotScaffoldNextStepLine {
    return @(
        'Next steps:'
        'Review AGENTS.md and CONTRIBUTING.md'
        'Invoke-NovaTest'
        'Test-NovaBuild'
    )
}
