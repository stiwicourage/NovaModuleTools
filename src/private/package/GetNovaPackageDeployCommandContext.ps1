function Get-NovaPackageDeployCommandContext {
    param([System.Collections.IDictionary]$BoundParameters)

    $uploadOption = New-NovaPackageUploadOption -BoundParameters $BoundParameters
    $workflowContext = Get-NovaPackageUploadWorkflowContext -BoundParameters $BoundParameters -ProjectInfo (Get-NovaProjectInfo) -UploadOption $uploadOption
    Write-NovaPackageUploadWorkflowContext -WorkflowContext $workflowContext
    return $workflowContext
}
