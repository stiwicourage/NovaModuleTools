function Get-NovaPublishCommandContext {
    param([System.Collections.IDictionary]$BoundParameters, [switch]$WhatIfEnabled)

    $workflowParams = Get-NovaShouldProcessForwardingParameter -WhatIfEnabled:$WhatIfEnabled
    $workflowContext = Get-NovaPublishWorkflowContext -ProjectInfo (Get-NovaProjectInfo) -PublishOption (Get-NovaPublishCommandOption -BoundParameters $BoundParameters) -WorkflowParams $workflowParams -WorkflowSettings @{WorkflowName = 'publish'; IncludeLocalPublishActivation = $true}
    Write-NovaPublishWorkflowContext -WorkflowContext $workflowContext
    return $workflowContext
}

function Get-NovaPublishCommandOption {
    [OutputType([hashtable])]
    param([System.Collections.IDictionary]$BoundParameters)

    return @{
        Local = [bool]$BoundParameters['Local']
        Repository = $BoundParameters['Repository']
        ModuleDirectoryPath = $BoundParameters['ModuleDirectoryPath']
        ApiKey = $BoundParameters['ApiKey']
        SkipTests = [bool]$BoundParameters['SkipTests']
        ContinuousIntegration = [bool]$BoundParameters['ContinuousIntegration']
        OverrideWarning = [bool]$BoundParameters['OverrideWarning']
    }
}
