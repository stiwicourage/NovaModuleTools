function Get-NovaReleaseCommandContext {
    param($Request, [switch]$WhatIfEnabled)

    Push-Location -LiteralPath $Request.Path
    try {
        $workflowParams = Get-NovaShouldProcessForwardingParameter -WhatIfEnabled:$WhatIfEnabled
        $workflowContext = Get-NovaPublishWorkflowContext -ProjectInfo (Get-NovaProjectInfo) -PublishOption $Request.PublishOption -WorkflowParams $workflowParams -WorkflowSettings @{WorkflowName = 'release'; Release = $true}
        Write-NovaPublishWorkflowContext -WorkflowContext $workflowContext
        return $workflowContext
    } finally {
        Pop-Location
    }
}
