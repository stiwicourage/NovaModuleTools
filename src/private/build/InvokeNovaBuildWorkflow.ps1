function Invoke-NovaBuildWorkflow {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $activity = 'Building Nova module'

    try {
        Invoke-NovaBuildWorkflowStepList -Activity $activity -WorkflowContext $WorkflowContext

        if (Test-NovaBuildWorkflowFlag -WorkflowContext $WorkflowContext -Name 'ContinuousIntegrationRequested') {
            Invoke-NovaBuildContinuousIntegrationRefresh -ProjectInfo $WorkflowContext.ProjectInfo -Activity $activity
            return
        }
    } finally {
        Write-Progress -Activity $activity -Completed
    }

    Write-NovaBuildWorkflowResult -ProjectInfo $WorkflowContext.ProjectInfo
}

function Invoke-NovaBuildWorkflowStepList {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Activity, [Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $overrideWarningRequested = Test-NovaBuildWorkflowFlag -WorkflowContext $WorkflowContext -Name 'OverrideWarningRequested'
    foreach ($step in (Get-NovaBuildWorkflowStepList)) {
        Invoke-NovaBuildWorkflowStep -Activity $Activity -Step $step -ArgumentList $WorkflowContext.ProjectInfo, $overrideWarningRequested
    }
}

function Invoke-NovaBuildContinuousIntegrationRefresh {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][string]$Activity)

    Write-NovaBuildWorkflowResult -ProjectInfo $ProjectInfo
    Invoke-NovaBuildWorkflowStep -Activity $Activity -Step @{Status = 'Refreshing the current session with the built module'; PercentComplete = 98; Action = {$null = Import-NovaBuiltModuleForCi -ProjectInfo $ProjectInfo}}
}

function Test-NovaBuildWorkflowFlag {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [Parameter(Mandatory)][string]$Name)

    return ($WorkflowContext.PSObject.Properties.Name -contains $Name) -and [bool]$WorkflowContext.$Name
}

function Get-NovaBuildWorkflowStepList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        @{Status = 'Validating public command layout'; PercentComplete = 10; Action = {param($Project, $Override) Assert-NovaPublicFunctionFileLayout -ProjectInfo $Project -OverrideWarningRequested:$Override}}
        @{Status = 'Resetting dist output'; PercentComplete = 20; Action = {param($Project) Reset-ProjectDist -ProjectInfo $Project -Confirm:$false}}
        Get-NovaBuildOutputStepList
    )
}

function Get-NovaBuildOutputStepList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        @{Status = 'Building module output'; PercentComplete = 35; Action = {param($Project) Build-Module -ProjectInfo $Project}}
        @{Status = 'Validating duplicate function names'; PercentComplete = 50; Action = {param($Project) Invoke-NovaBuildDuplicateValidation -ProjectInfo $Project}}
        @{Status = 'Writing module manifest'; PercentComplete = 65; Action = {param($Project) Build-Manifest -ProjectInfo $Project}}
        @{Status = 'Building command help'; PercentComplete = 78; Action = {param($Project) Build-Help -ProjectInfo $Project}}
        @{Status = 'Copying project resources'; PercentComplete = 88; Action = {param($Project) Copy-ProjectResource -ProjectInfo $Project}}
        @{Status = 'Checking update notifications'; PercentComplete = 94; Action = {Invoke-NovaModuleUpdateNotificationSafely}}
    )
}

function Invoke-NovaBuildWorkflowStep {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Activity, [Parameter(Mandatory)][hashtable]$Step, [object[]]$ArgumentList = @())

    Write-Progress -Activity $Activity -Status $Step.Status -PercentComplete $Step.PercentComplete
    & $Step.Action @ArgumentList
}

function Write-NovaBuildWorkflowResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    Write-Message "Built Nova module: $( $ProjectInfo.ProjectName )" -color Green
    Write-Message "Output module: $( $ProjectInfo.OutputModuleDir )"
    Write-Message 'Next steps:'
    Write-Message 'Invoke-NovaTest'
    Write-Message 'Test-NovaBuild'
}

function Invoke-NovaBuildDuplicateValidation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    if (-not $ProjectInfo.FailOnDuplicateFunctionNames) {
        return
    }

    Assert-BuiltModuleHasNoDuplicateFunctionName -ProjectInfo $ProjectInfo
}
