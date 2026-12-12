function Complete-NovaModuleVersionUpdate {
    param($WorkflowContext, [switch]$ShouldRun, [switch]$WhatIfEnabled)

    $result = Invoke-NovaVersionUpdateWorkflow -WorkflowContext $WorkflowContext -ShouldRun:$ShouldRun -WhatIfEnabled:$WhatIfEnabled
    if ($null -eq $result) { return }

    Write-NovaVersionUpdateResultOutput -Result $result
    return $result
}
