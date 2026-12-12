function Get-NovaPublishWorkflowResolvedResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$WhatIfEnabled
    )

    return [pscustomobject]@{
        StatusMessage = Get-NovaPublishWorkflowStatusMessage -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled
        PublishTarget = $WorkflowContext.PublishInvocation.Target
        SkipTestsRequested = $WorkflowContext.SkipTestsRequested
        LocalManifestPath = Get-NovaPublishWorkflowLocalManifestPath -WorkflowContext $WorkflowContext
        NextStepLines = @(Get-NovaPublishWorkflowNextStepLine -WorkflowContext $WorkflowContext -WhatIfEnabled:$WhatIfEnabled)
    }
}

function Get-NovaPublishWorkflowLocalManifestPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    if ($WorkflowContext.PSObject.Properties.Name -notcontains 'LocalPublishActivation') {
        return $null
    }

    return Get-NovaPublishWorkflowPropertyValue -InputObject $WorkflowContext.LocalPublishActivation -Name 'ManifestPath'
}

function Get-NovaPublishWorkflowPropertyValue {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$InputObject,
        [Parameter(Mandatory)][string]$Name
    )

    if ($null -eq $InputObject) { return $null }
    if ($InputObject -is [System.Collections.IDictionary]) { return $InputObject.Contains($Name) ? $InputObject[$Name] : $null }
    $property = $InputObject.PSObject.Properties[$Name]
    return $null -ne $property ? $property.Value : $null
}
