function Complete-NovaModuleSelfUpdate {
    param($WorkflowContext, [switch]$ShouldRun, [switch]$WhatIfEnabled)

    $plan = $WorkflowContext.Plan
    if (-not $ShouldRun) { $plan.Cancelled = (-not $WhatIfEnabled) -and $plan.UpdateAvailable }

    $result = Invoke-NovaModuleSelfUpdateWorkflow -WorkflowContext $WorkflowContext -ShouldRun:$ShouldRun
    Write-NovaModuleReleaseNotesLink -ReleaseNotesUri $result.ReleaseNotesUri
    return $result
}
