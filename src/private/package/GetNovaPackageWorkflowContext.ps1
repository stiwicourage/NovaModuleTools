function Get-NovaPackageWorkflowContext {
    [CmdletBinding()]
    param([pscustomobject]$ProjectInfo, [hashtable]$WorkflowParams = @{}, [switch]$SkipTestsRequested, [switch]$OverrideWarningRequested)

    $projectInfo = Get-NovaPackageWorkflowProjectInfo -ProjectInfo $ProjectInfo
    $packageMetadataList = @(Get-NovaPackageMetadataList -ProjectInfo $projectInfo)
    $packageMetadataList | ForEach-Object {Assert-NovaPackageMetadata -PackageMetadata $_}

    return [pscustomobject]([ordered]@{
        ProjectInfo = $projectInfo
        WorkflowParams = $WorkflowParams
        SkipTestsRequested = $SkipTestsRequested.IsPresent
        OverrideWarningRequested = $OverrideWarningRequested.IsPresent
        PackageMetadataList = $packageMetadataList
    } + (Get-NovaPackageWorkflowDerivedField -PackageMetadataList $packageMetadataList -SkipTestsRequested:$SkipTestsRequested))
}

function Get-NovaPackageWorkflowDerivedField {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][object[]]$PackageMetadataList, [switch]$SkipTestsRequested)

    return [ordered]@{
        ModulePath = Get-NovaPackageWorkflowModulePath
        Target = Get-NovaPackageWorkflowTarget -PackageMetadataList $PackageMetadataList
        Operation = Get-NovaPackageWorkflowOperation -PackageMetadataList $PackageMetadataList -SkipTestsRequested:$SkipTestsRequested
    }
}

function Get-NovaPackageWorkflowProjectInfo {
    [CmdletBinding()]
    param(
        [pscustomobject]$ProjectInfo
    )

    if ($null -ne $ProjectInfo) {
        return $ProjectInfo
    }

    return Get-NovaProjectInfo
}

function Get-NovaPackageWorkflowModulePath {
    [CmdletBinding()]
    param()

    return $ExecutionContext.SessionState.Module.Path
}

function Get-NovaPackageWorkflowTarget {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object[]]$PackageMetadataList
    )

    return (@($PackageMetadataList.PackagePath) -join ', ')
}

function Get-NovaPackageWorkflowOperation {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][object[]]$PackageMetadataList, [switch]$SkipTestsRequested)

    $validationText = $SkipTestsRequested ? 'built module output with tests skipped' : 'built and tested module output'
    $subject = @($PackageMetadataList).Count -eq 1 ? "$( $PackageMetadataList[0].Type ) package" : 'package artifacts'
    return "Create $subject from $validationText"
}
