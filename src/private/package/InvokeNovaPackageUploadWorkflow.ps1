function Invoke-NovaPackageUploadWorkflow {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [object[]]$UploadArtifactList = @())

    $resolvedUploadArtifactList = @(Get-NovaResolvedPackageUploadArtifactList -WorkflowContext $WorkflowContext -UploadArtifactList $UploadArtifactList)
    if ($resolvedUploadArtifactList.Count -eq 0) {
        return @()
    }

    try {
        return @(Invoke-NovaPackageUploadArtifactSequence -UploadArtifactList $resolvedUploadArtifactList)
    } finally {
        Complete-NovaPackageUploadProgress
    }
}

function Invoke-NovaPackageUploadArtifactSequence {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][object[]]$UploadArtifactList)

    $uploadResult = @()
    for ($index = 0; $index -lt $UploadArtifactList.Count; $index++) {
        Write-NovaPackageUploadProgress -UploadArtifact $UploadArtifactList[$index] -CurrentIndex ($index + 1) -TotalCount $UploadArtifactList.Count
        $uploadResult += Invoke-NovaPackageArtifactUpload -UploadArtifact $UploadArtifactList[$index]
    }

    return $uploadResult
}

function Get-NovaResolvedPackageUploadArtifactList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [object[]]$UploadArtifactList = @()
    )

    if (@($UploadArtifactList).Count -gt 0) {
        return @($UploadArtifactList)
    }

    return @($WorkflowContext.UploadArtifactList)
}

function Write-NovaPackageUploadProgress {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$UploadArtifact, [Parameter(Mandatory)][int]$CurrentIndex, [Parameter(Mandatory)][int]$TotalCount)

    $percentComplete = [int](($CurrentIndex - 1) * 100 / $TotalCount)
    $status = [string]::IsNullOrWhiteSpace([string]$UploadArtifact.PackageFileName) ? "Uploading artifact $CurrentIndex of $TotalCount" : "Uploading $( $UploadArtifact.PackageFileName ) ($CurrentIndex of $TotalCount)"

    Write-Progress -Activity 'Uploading package artifacts' -Status $status -PercentComplete $percentComplete
}

function Complete-NovaPackageUploadProgress {
    [CmdletBinding()]
    param()

    Write-Progress -Activity 'Uploading package artifacts' -Completed
}
