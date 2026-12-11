function Build-Manifest {
    [CmdletBinding()]
    param([pscustomobject]$ProjectInfo)

    Write-Verbose 'Building psd1 data file Manifest'
    $data = Get-NovaBuildProjectInfo -ProjectInfo $ProjectInfo
    $allowedParameter = (Get-Command New-ModuleManifest).Parameters.Keys
    Assert-ManifestSchema -Manifest $data.Manifest -AllowedParameter $allowedParameter
    $manifestParameters = Get-NovaManifestCoreParameterTable -Data $data
    Add-AllowedManifestParameterEntry -ManifestParameters $manifestParameters -Manifest $data.Manifest -AllowedParameter $allowedParameter
    New-NovaModuleManifestFile -ManifestParameters $manifestParameters

    if ($data.Manifest.Contains('PrivateData') -and $data.Manifest['PrivateData'] -is [System.Collections.IDictionary]) {
        Update-ManifestPrivateData -ManifestPath $data.ManifestFilePSD1 -PrivateData $data.Manifest['PrivateData']
        Assert-GeneratedManifestPrivateDataCanBeImported -ManifestPath $data.ManifestFilePSD1
    }
}

function Get-NovaManifestCoreParameterTable {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)]$Data)

    $exportDefinition = Get-ManifestExportDefinition -PublicDir $Data.PublicDir
    $sv = [semver]$Data.Version
    $parameters = @{
        Path = $Data.ManifestFilePSD1; Description = $Data.Description
        FunctionsToExport = $exportDefinition.FunctionToExport
        AliasesToExport = $exportDefinition.AliasToExport
        RootModule = "$( $Data.ProjectName ).psm1"
        ModuleVersion = [version]$sv
    }

    return $parameters + (Get-NovaManifestResourceParameterTable -Data $Data) + (Get-NovaManifestPrereleaseParameterTable -Version $sv)
}

function Get-NovaManifestPrereleaseParameterTable {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][semver]$Version)

    return $Version.PreReleaseLabel ? @{Prerelease = $Version.PreReleaseLabel} : @{}
}

function Get-NovaManifestResourceParameterTable {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)]$Data)

    $resourceArgument = @{ResourcesDir = $Data.ResourcesDir; CopyResourcesToModuleRoot = $Data.CopyResourcesToModuleRoot}

    return @{
        FormatsToProcess = Get-ManifestResourceFilePath @resourceArgument -Filter '*Format.ps1xml'
        TypesToProcess = Get-ManifestResourceFilePath @resourceArgument -Filter '*Types.ps1xml'
    }
}

function New-NovaModuleManifestFile {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)][hashtable]$ManifestParameters)

    try {
        New-ModuleManifest @ManifestParameters
    } catch {
        Stop-NovaOperation -Message ('Failed to create Manifest: {0}' -f $_.Exception.Message) -ErrorId 'Nova.Dependency.ModuleManifestCreationFailed' -Category OpenError -TargetObject $ManifestParameters.Path
    }
}

function Assert-GeneratedManifestPrivateDataCanBeImported {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ManifestPath
    )

    try {
        $null = Import-PowerShellDataFile -LiteralPath $ManifestPath -ErrorAction Stop
    } catch {
        Stop-NovaOperation -Message ('Generated manifest contains invalid PrivateData: {0}' -f $_.Exception.Message) -ErrorId 'Nova.Dependency.ModuleManifestPrivateDataValidationFailed' -Category InvalidData -TargetObject $ManifestPath
    }
}

function Get-ManifestExportDefinition {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$PublicDir)

    $publicFileList = @(Get-ChildItem -Path $PublicDir -Filter *.ps1)

    return [pscustomobject]@{
        FunctionToExport = @($publicFileList | ForEach-Object {Get-FunctionNameFromFile -filePath $_.FullName})
        AliasToExport = @($publicFileList | ForEach-Object {Get-AliasInFunctionFromFile -filePath $_.FullName})
    }
}

function Get-ManifestResourceFilePath {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][string]$ResourcesDir,
        [Parameter(Mandatory)][string]$Filter,
        [switch]$CopyResourcesToModuleRoot
    )

    $prefix = $CopyResourcesToModuleRoot ? '' : 'resources/'

    return @(Get-ChildItem -Path $ResourcesDir -File -Filter $Filter -ErrorAction SilentlyContinue | ForEach-Object {"$prefix$( $_.Name )"})
}

function Add-AllowedManifestParameterEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$ManifestParameters,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Manifest,
        [Parameter(Mandatory)][string[]]$AllowedParameter
    )

    $eligibleName = @($Manifest.Keys | Where-Object {$_ -ne 'PrivateData' -and $AllowedParameter -contains $_ -and $Manifest.$_})
    foreach ($name in $eligibleName) {
        $ManifestParameters.add($name, $Manifest.$name)
    }
}
