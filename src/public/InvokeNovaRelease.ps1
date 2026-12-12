function Invoke-NovaRelease {
    [CmdletBinding(DefaultParameterSetName = 'Local', SupportsShouldProcess = $true)]
    param([Parameter(ParameterSetName = 'Local')][switch]$Local, [Parameter(ParameterSetName = 'Repository', Mandatory)][string]$Repository, [Parameter(ParameterSetName = 'Local')][Parameter(ParameterSetName = 'Repository')][string]$ModuleDirectoryPath, [Parameter(ParameterSetName = 'Local')][Parameter(ParameterSetName = 'Repository')][string]$ApiKey)

    dynamicparam {
        return Get-NovaDynamicReleaseParameterDictionary
    }

    begin {
        $request = Get-NovaReleaseCommandRequest -BoundParameters $PSBoundParameters -ParameterSetName $PSCmdlet.ParameterSetName
        $workflowContext = Get-NovaReleaseCommandContext -Request $request -WhatIfEnabled:$WhatIfPreference
        $shouldRun = $PSCmdlet.ShouldProcess($workflowContext.Target, $workflowContext.Operation)
        if (-not $shouldRun -and -not $WhatIfPreference) { return }

        return Invoke-NovaReleaseWorkflowAtPath -Path $request.Path -WorkflowContext $workflowContext
    }
}
