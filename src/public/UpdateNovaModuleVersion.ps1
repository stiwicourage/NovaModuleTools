function Update-NovaModuleVersion {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param([string]$Path = (Get-Location).Path, [switch]$Preview, [switch]$ContinuousIntegration, [switch]$OverrideWarning)

    $projectRoot = (Resolve-Path -LiteralPath $Path).Path
    $ciActivation = Invoke-NovaVersionUpdateCiActivation -ProjectRoot $projectRoot -Parameters $PSBoundParameters -ContinuousIntegration:$ContinuousIntegration -WhatIfEnabled:$WhatIfPreference
    if ($ciActivation.ShouldReturn) { return $ciActivation.Result }

    $workflowContext = Get-NovaVersionUpdateWorkflowContext -ProjectRoot $projectRoot -PreviewRelease:$Preview -ContinuousIntegrationRequested:$ContinuousIntegration -OverrideWarningRequested:$OverrideWarning
    $shouldRun = $PSCmdlet.ShouldProcess($workflowContext.Target, $workflowContext.Action)
    return Complete-NovaModuleVersionUpdate -WorkflowContext $workflowContext -ShouldRun:$shouldRun -WhatIfEnabled:$WhatIfPreference
}
