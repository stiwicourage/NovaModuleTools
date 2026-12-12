function Invoke-NovaModuleInitializationWorkflow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $progressActivity = 'Creating Nova module scaffold'

    try {
        foreach ($step in Get-NovaModuleInitializationStepList -WorkflowContext $WorkflowContext) {
            Invoke-NovaModuleInitializationStep -Activity $progressActivity -Step $step -WorkflowContext $WorkflowContext
        }
    } finally {
        Write-Progress -Activity $progressActivity -Completed
    }

    Write-NovaModuleInitializationResult -WorkflowContext $WorkflowContext
}

function Get-NovaModuleInitializationStepList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $answerSet = $WorkflowContext.AnswerSet
    $stepList = @(
        @{Enabled = $true; Status = 'Creating scaffold files'; PercentComplete = 25; Action = {param($Context) Initialize-NovaModuleScaffold -Answer $Context.AnswerSet -Paths $Context.Layout -Example:$Context.Example}}
        @{Enabled = $true; Status = 'Writing project.json'; PercentComplete = 60; Action = {param($Context) Write-NovaModuleProjectJson -Answer $Context.AnswerSet -ProjectJsonFile $Context.Layout.ProjectJsonFile -Example:$Context.Example}}
        @{Enabled = $true; Status = 'Writing VS Code settings'; PercentComplete = 75; Action = {param($Context) Write-NovaVsCodeSettings -ProjectRoot $Context.Layout.Project}}
        @{Enabled = $answerSet.EnableAgenticCopilot -eq 'Yes'; Status = 'Applying Agentic Copilot starter'; PercentComplete = 85; Action = {param($Context) Initialize-NovaModuleAgenticCopilotScaffold -Answer $Context.AnswerSet -ProjectRoot $Context.Layout.Project -Example:$Context.Example}}
        @{Enabled = $answerSet.EnableGit -eq 'Yes'; Status = 'Initializing Git and creating the initial commit'; PercentComplete = 95; Action = {param($Context) Complete-ScaffoldGitRepository -WorkflowContext $Context}}
    )

    return @($stepList | Where-Object {$_.Enabled})
}

function Invoke-NovaModuleInitializationStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Activity,
        [Parameter(Mandatory)][hashtable]$Step,
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    Write-Progress -Activity $Activity -Status $Step.Status -PercentComplete $Step.PercentComplete
    & $Step.Action $WorkflowContext
}

function Write-NovaModuleInitializationResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    Write-Message ("Created Nova module scaffold: $( $WorkflowContext.AnswerSet.ProjectName )") -color Green
    Write-Message ("Project root: $( $WorkflowContext.Layout.Project )")

    foreach ($line in (Get-NovaModuleInitializationNextStepLine -WorkflowContext $WorkflowContext)) {
        Write-Message $line
    }
}

function Get-NovaModuleInitializationNextStepLine {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $closingStepList = $WorkflowContext.Example ? @('Invoke-NovaTest', 'Test-NovaBuild') : @('Invoke-NovaBuild')
    return @('Next steps:', "Set-Location $( $WorkflowContext.Layout.Project )") + $closingStepList
}
