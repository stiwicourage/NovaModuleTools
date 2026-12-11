function Get-NovaReleaseWorkflowResolvedResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    return [pscustomobject]@{
        ProjectInfo = $WorkflowContext.ProjectInfo
        PublishTarget = $WorkflowContext.PublishInvocation.Target
        SkipTestsRequested = ($WorkflowContext.PSObject.Properties.Name -contains 'SkipTestsRequested') -and $WorkflowContext.SkipTestsRequested
        NextStepLines = @(Get-NovaReleaseWorkflowNextStepLine -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled)
        WhatIfEnabled = [bool]$WhatIfEnabled
    }
}
