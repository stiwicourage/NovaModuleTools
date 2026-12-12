function Get-NovaPackageSourceFileList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $outputModuleDir = $ProjectInfo.OutputModuleDir
    if (-not (Test-Path -LiteralPath $outputModuleDir)) {
        Stop-NovaOperation -Message "Built module output not found: $outputModuleDir. Run Invoke-NovaBuild before packaging." -ErrorId 'Nova.Environment.PackageBuildOutputNotFound' -Category ObjectNotFound -TargetObject $outputModuleDir
    }

    $sourceFiles = @(Get-ChildItem -LiteralPath $outputModuleDir -File -Recurse | Sort-Object FullName)
    if ($sourceFiles.Count -eq 0) {
        Stop-NovaOperation -Message "Built module output has no files to package: $outputModuleDir" -ErrorId 'Nova.Workflow.PackageBuildOutputEmpty' -Category InvalidOperation -TargetObject $outputModuleDir
    }

    return $sourceFiles
}

function Get-NovaPackageContentItemList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    return @(Get-NovaPackageSourceFileList -ProjectInfo $ProjectInfo | ForEach-Object {
        $relativePath = Get-NormalizedRelativePath -Root $ProjectInfo.OutputModuleDir -FullName $_.FullName
        [pscustomobject]@{SourcePath = $_.FullName; PackagePath = "$( $PackageMetadata.ContentRoot )/$relativePath"}
    })
}
