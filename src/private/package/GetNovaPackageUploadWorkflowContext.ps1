function Get-NovaPackageUploadWorkflowContext {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$BoundParameters, [pscustomobject]$ProjectInfo, [pscustomobject]$UploadOption)

    $resolvedProjectInfo = $ProjectInfo ?? (Get-NovaProjectInfo)
    $resolvedUploadOption = $UploadOption ?? (New-NovaPackageUploadOption -BoundParameters $BoundParameters)

    $uploadArtifactList = @(Resolve-NovaPackageUploadInvocation -ProjectInfo $resolvedProjectInfo -UploadOption $resolvedUploadOption)

    return [pscustomobject]@{
        ProjectInfo = $resolvedProjectInfo
        UploadOption = $resolvedUploadOption
        UploadArtifactList = $uploadArtifactList
        Target = Get-NovaPackageUploadWorkflowTarget -UploadArtifactList $uploadArtifactList
        Operation = Get-NovaPackageUploadWorkflowOperation -UploadArtifactList $uploadArtifactList
    }
}
