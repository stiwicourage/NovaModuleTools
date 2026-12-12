function Add-NovaProjectInfoBooleanDefault {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$ProjectData)

    $booleanDefaults = [ordered]@{BuildRecursiveFolders = $true; FailOnDuplicateFunctionNames = $true; SetSourcePath = $true; CopyResourcesToModuleRoot = $false; ExportProjectJsonSchema = $false}
    foreach ($defaultEntry in $booleanDefaults.GetEnumerator()) {
        $ProjectData[$defaultEntry.Key] = $ProjectData.Contains($defaultEntry.Key) ? [bool]$ProjectData[$defaultEntry.Key] : $defaultEntry.Value
    }
}

function Get-NovaProjectInfoBaseData {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $jsonData = $WorkflowContext.JsonData
    $projectData = [ordered]@{ProjectJSON = $WorkflowContext.ProjectJson}
    foreach ($key in $jsonData.Keys) {
        $projectData[$key] = $jsonData[$key]
    }

    Add-NovaProjectInfoBooleanDefault -ProjectData $projectData
    $projectData['Preamble'] = @(Get-ProjectPreamble -ProjectData $jsonData)
    $projectData.PSTypeName = 'MTProjectInfo'
    return $projectData
}

function Get-NovaProjectInfoOutputMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][string]$ProjectRoot, [Parameter(Mandatory)][string]$ProjectName)

    $outputDir = [System.IO.Path]::Join($ProjectRoot, 'dist')
    $outputModuleDir = [System.IO.Path]::Join($outputDir, $ProjectName)
    return [ordered]@{
        OutputDir = $outputDir
        OutputModuleDir = $outputModuleDir
        ModuleFilePSM1 = [System.IO.Path]::Join($outputModuleDir, "$ProjectName.psm1")
        ManifestFilePSD1 = [System.IO.Path]::Join($outputModuleDir, "$ProjectName.psd1")
    }
}

function Get-NovaProjectInfoDirectoryMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][string]$ProjectRoot, [Parameter(Mandatory)][string]$ProjectName)

    $directoryMap = [ordered]@{
        ProjectRoot = $ProjectRoot
        PublicDir = [System.IO.Path]::Join($ProjectRoot, 'src', 'public')
        PrivateDir = [System.IO.Path]::Join($ProjectRoot, 'src', 'private')
        ClassesDir = [System.IO.Path]::Join($ProjectRoot, 'src', 'classes')
        ResourcesDir = [System.IO.Path]::Join($ProjectRoot, 'src', 'resources')
        TestsDir = [System.IO.Path]::Join($ProjectRoot, 'tests')
        DocsDir = [System.IO.Path]::Join($ProjectRoot, 'docs')
    }

    return $directoryMap + (Get-NovaProjectInfoOutputMap -ProjectRoot $ProjectRoot -ProjectName $ProjectName)
}

function Get-NovaProjectInfoResult {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext, [switch]$Version)

    if ($Version) {
        return $WorkflowContext.JsonData.Version
    }

    $projectRoot = $WorkflowContext.ProjectRoot
    $projectData = Get-NovaProjectInfoBaseData -WorkflowContext $WorkflowContext
    $projectData['Manifest'] = Get-NovaResolvedProjectManifestSettings -ProjectData $projectData
    $projectData['Package'] = Get-NovaResolvedProjectPackageSettings -ProjectData $projectData -ManifestSettings $projectData['Manifest'] -ProjectRoot $projectRoot
    foreach ($directoryEntry in (Get-NovaProjectInfoDirectoryMap -ProjectRoot $projectRoot -ProjectName $WorkflowContext.JsonData.ProjectName).GetEnumerator()) {
        $projectData[$directoryEntry.Key] = $directoryEntry.Value
    }

    return [pscustomobject]$projectData
}
