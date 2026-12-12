function Invoke-NovaReleaseWorkflowAtPath {
    param([string]$Path, $WorkflowContext)

    Push-Location -LiteralPath $Path
    try {
        return Invoke-NovaReleaseWorkflow -WorkflowContext $WorkflowContext
    } finally {
        Pop-Location
    }
}
