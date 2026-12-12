function Publish-NovaModule {
    [CmdletBinding(DefaultParameterSetName = 'Local', SupportsShouldProcess = $true)]
    param([Parameter(ParameterSetName = 'Local')][switch]$Local, [Parameter(ParameterSetName = 'Repository', Mandatory)][string]$Repository, [string]$ModuleDirectoryPath, [string]$ApiKey)

    dynamicparam {
        return Get-NovaDynamicDeliveryParameterDictionary
    }

    begin {
        $workflowContext = Get-NovaPublishCommandContext -BoundParameters $PSBoundParameters -WhatIfEnabled:$WhatIfPreference
        $shouldRun = $PSCmdlet.ShouldProcess($workflowContext.Target, $workflowContext.Operation)
        if (-not $shouldRun -and -not $WhatIfPreference) { return }

        Invoke-NovaPublishWorkflow -WorkflowContext $workflowContext -ShouldRun:$shouldRun
    }
}
