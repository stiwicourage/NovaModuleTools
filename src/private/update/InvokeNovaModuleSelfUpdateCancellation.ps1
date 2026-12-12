function Invoke-NovaModuleSelfUpdateCancellation {
    param($WorkflowContext)

    $WorkflowContext.Plan.Cancelled = $true
    return Invoke-NovaModuleSelfUpdateWorkflow -WorkflowContext $WorkflowContext -ShouldRun:$false
}
