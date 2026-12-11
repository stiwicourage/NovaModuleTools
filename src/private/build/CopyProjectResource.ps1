function Copy-ProjectResource {
    [CmdletBinding()]
    param([pscustomobject]$ProjectInfo)

    $data = Get-NovaBuildProjectInfo -ProjectInfo $ProjectInfo
    $resourceFolder = Get-ProjectResourceFolderPath -ProjectRoot $data.ProjectRoot
    $resourceItemList = (Test-Path $resourceFolder) ? @(Get-ProjectResourceItemList -ResourceFolder $resourceFolder) : @()
    if ($resourceItemList.Count -eq 0) {
        return
    }

    if ($data.CopyResourcesToModuleRoot) {
        Copy-ProjectResourceContentToModuleRoot -ItemList $resourceItemList -OutputModuleDir $data.OutputModuleDir
    } else {
        Copy-ProjectResourceFolderToOutputModuleDir -ResourceFolder $resourceFolder -OutputModuleDir $data.OutputModuleDir
    }
}
