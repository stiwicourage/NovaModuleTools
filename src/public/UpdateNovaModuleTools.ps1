function Update-NovaModuleTool {
    [CmdletBinding(SupportsShouldProcess = $true)]
    [Alias('Update-NovaModuleTools')]
    param()

    Import-NovaPSModuleUpdateDependency -Cmdlet $PSCmdlet
    $workflowContext = Get-NovaModuleSelfUpdateWorkflowContext -WorkflowParams @{WhatIf = [bool]$WhatIfPreference}
    if (-not (Confirm-NovaModuleSelfUpdateTarget -Cmdlet $PSCmdlet -Plan $workflowContext.Plan -WhatIfEnabled:$WhatIfPreference)) {
        return Invoke-NovaModuleSelfUpdateCancellation -WorkflowContext $workflowContext
    }

    $shouldRun = $workflowContext.Plan.UpdateAvailable -and $PSCmdlet.ShouldProcess($workflowContext.Plan.ModuleName, $workflowContext.Action)
    return Complete-NovaModuleSelfUpdate -WorkflowContext $workflowContext -ShouldRun:([bool]$shouldRun) -WhatIfEnabled:$WhatIfPreference
}
