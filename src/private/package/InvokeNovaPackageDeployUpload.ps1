function Invoke-NovaPackageDeployUpload {
    param($WorkflowContext)

    $result = @(Invoke-NovaPackageUploadWorkflow -WorkflowContext $WorkflowContext -UploadArtifactList $WorkflowContext.UploadArtifactList)
    Write-NovaPackageUploadResultOutput -Result $result
    return $result
}
