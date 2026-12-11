$qualitySourceRoot = Join-Path (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))) 'src/private/quality'
foreach ($fileName in @(
    'GetNovaTestWorkflowContext.ps1', 'GetNovaTestWorkflowOperation.ps1', 'AssertNovaPesterAvailable.ps1'
    'GetNovaSupportedPesterModuleSpecification.ps1', 'GetNovaPesterVersionRangeText.ps1', 'GetNovaPesterModuleRequirement.ps1'
    'GetNovaPesterSettingValue.ps1', 'GetNovaTestOptionValue.ps1', 'GetNovaDiscoveredTestPathState.ps1'
    'GetNovaTestWorkflowProfile.ps1', 'GetNovaTestWorkflowPesterConfiguration.ps1', 'GetNovaEnabledPesterCodeCoverageSetting.ps1'
    'GetNovaPesterCoverageConfigurationState.ps1', 'GetNovaResolvedPesterCoveragePath.ps1'
    'ResolveNovaPesterProjectPath.ps1', 'GetNovaPesterPathOptionValue.ps1'
)) {
    . (Join-Path $qualitySourceRoot $fileName)
}

function Test-ProjectSchema {
    param($Name)
}

function Stop-NovaOperation {
    param($Message, $ErrorId, $Category, $TargetObject)

    throw $Message
}

function Get-NovaProjectInfo {
}

function New-PesterConfiguration {
    param($Hashtable)
}

function Get-NovaPesterRunPath {
    param($ProjectInfo, $IncludePattern, $ExcludePattern)

    $script:lastRunPathRequest = [pscustomobject]@{
        ProjectInfo = $ProjectInfo
        IncludePattern = $IncludePattern
        ExcludePattern = $ExcludePattern
    }

    return @(Join-Path $ProjectInfo.ProjectRoot 'tests/Example.Tests.ps1')
}
function Get-NovaPesterTestResultPath {
    param($ProjectRoot, $FileName)

    $script:lastResultPathRequest = [pscustomobject]@{
        ProjectRoot = $ProjectRoot
        FileName = $FileName
    }

    return (Join-Path $ProjectRoot $FileName)
}
function Initialize-NovaPesterExecutionConfiguration {
    param($PesterConfig, $BoundParameters, $ExecutionOption)

    $script:lastExecutionConfigurationRequest = [pscustomobject]@{
        PesterConfig = $PesterConfig
        BoundParameters = $BoundParameters
        ExecutionOption = $ExecutionOption
    }
}
function Get-NovaShouldProcessForwardingParameter {
    param([switch]$WhatIfEnabled)

    return @{}
}

function Write-NovaPesterTestResultArtifact {
}

function Write-NovaPesterTestResultReport {
}

function New-TestPesterConfig {
    return [pscustomobject]@{
        Run = [pscustomobject]@{Path = $null; PassThru = $false; Exit = $false; Throw = $false}
        Filter = [pscustomobject]@{Tag = @(); ExcludeTag = @()}
        Output = [pscustomobject]@{Verbosity = 'Detailed'; RenderMode = 'Auto'}
        TestResult = [pscustomobject]@{Enabled = $true; OutputPath = $null}
        CodeCoverage = [pscustomobject]@{
            Enabled = $true
            CoveragePercentTarget = 80
            OutputPath = [pscustomobject]@{Value = 'artifacts/coverage.xml'}
            Path = $null
        }
    }
}

function New-TestProjectInfo {
    param(
        [Parameter(Mandatory)][object]$PesterSettings,
        [AllowNull()][object[]]$ManifestRequiredModules = $null,
        [string]$ProjectRoot = (Join-Path $TestDrive 'nova-project')
    )

    $requiredModules = $ManifestRequiredModules
    if ($null -eq $requiredModules) {
        $requiredModules = @(
            [ordered]@{
                ModuleName = 'Pester'
                ModuleVersion = '5.7.1'
                MaximumVersion = '5.10.0'
            }
        )
    }

    return [pscustomobject]@{
        Pester = $PesterSettings
        Manifest = [ordered]@{
            RequiredModules = @($requiredModules)
        }
        BuildRecursiveFolders = $true
        TestsDir = (Join-Path $ProjectRoot 'tests')
        ProjectRoot = $ProjectRoot
        ProjectName = 'NovaProject'
        ModuleFilePSM1 = (Join-Path $ProjectRoot 'dist/TestProject/TestProject.psm1')
    }
}
