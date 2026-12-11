function Get-NovaTestWorkflowContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$TestOption,
        [Parameter(Mandatory)][hashtable]$BoundParameters
    )

    $projectInfo = Get-NovaProjectInfo
    Test-ProjectSchema | Out-Null
    $specification = Assert-NovaPesterAvailable -ProjectInfo $projectInfo
    $workflowProfile = Get-NovaTestWorkflowProfile -TestOption $TestOption
    $pesterConfig = New-NovaTestWorkflowPesterConfig -ProjectInfo $projectInfo -WorkflowProfile $workflowProfile -PesterModuleSpecification $specification
    $part = @{ProjectInfo = $projectInfo; WorkflowProfile = $workflowProfile; PesterModuleSpecification = $specification; PesterConfig = $pesterConfig; BoundParameters = $BoundParameters}
    $runPath = Set-NovaTestWorkflowRunConfiguration -Part $part -TestOption $TestOption

    return New-NovaTestWorkflowContextObject -Part $part -RunPath $runPath
}

function New-NovaTestWorkflowPesterConfig {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds an in-memory configuration object only.')]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][pscustomobject]$WorkflowProfile,
        [Parameter(Mandatory)][pscustomobject]$PesterModuleSpecification
    )

    $pesterConfig = New-PesterConfiguration -Hashtable $ProjectInfo.Pester
    Add-Member -InputObject $pesterConfig -MemberType NoteProperty -Name PesterModuleSpecification -Value $PesterModuleSpecification -Force
    $coverageConfiguration = Get-NovaPesterCoverageConfigurationState -ProjectInfo $ProjectInfo -CoverageEnabled:$WorkflowProfile.CoverageEnabled
    Set-NovaTestWorkflowCodeCoverage -PesterConfig $pesterConfig -CoverageConfiguration $coverageConfiguration -ProjectRoot $ProjectInfo.ProjectRoot

    return $pesterConfig
}

function Set-NovaTestWorkflowCodeCoverage {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Mutates an in-memory configuration object only.')]
    param(
        [Parameter(Mandatory)][object]$PesterConfig,
        [Parameter(Mandatory)][pscustomobject]$CoverageConfiguration,
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    $coverage = $PesterConfig.CodeCoverage
    $coverage.Enabled = $CoverageConfiguration.Enabled
    $coverage.Path = $CoverageConfiguration.Path
    $coverage.OutputPath = Get-NovaResolvedCoverageOutputPath -Coverage $coverage -ProjectRoot $ProjectRoot
    if ($null -eq $CoverageConfiguration.CoveragePercentTarget) { return }
    $coverage.CoveragePercentTarget = $CoverageConfiguration.CoveragePercentTarget
}

function Get-NovaResolvedCoverageOutputPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Coverage,
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    $outputPath = Get-NovaPesterPathOptionValue -InputObject (Get-NovaPesterSettingValue -InputObject $Coverage -Name 'OutputPath')

    return Resolve-NovaPesterProjectPath -ProjectRoot $ProjectRoot -Path $outputPath
}

function Set-NovaTestWorkflowRunConfiguration {
    [CmdletBinding()]
    [OutputType([object[]])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Mutates an in-memory configuration object only.')]
    param(
        [Parameter(Mandatory)][hashtable]$Part,
        [Parameter(Mandatory)][hashtable]$TestOption
    )

    $workflowProfile = $Part.WorkflowProfile
    $runPath = @(Get-NovaPesterRunPath -ProjectInfo $Part.ProjectInfo -IncludePattern $workflowProfile.IncludePattern -ExcludePattern $workflowProfile.ExcludePattern)
    Set-NovaTestWorkflowRunSetting -PesterConfig $Part.PesterConfig -RunPath $runPath
    Set-NovaTestWorkflowTagFilter -PesterConfig $Part.PesterConfig -TestOption $TestOption
    Initialize-NovaPesterExecutionConfiguration -PesterConfig $Part.PesterConfig -BoundParameters $Part.BoundParameters -ExecutionOption (Get-NovaTestWorkflowExecutionOption -TestOption $TestOption -ProjectInfo $Part.ProjectInfo)

    return , $runPath
}

function Set-NovaTestWorkflowRunSetting {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Mutates an in-memory configuration object only.')]
    param(
        [Parameter(Mandatory)][object]$PesterConfig,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RunPath
    )

    $run = $PesterConfig.Run
    $run.Path = $RunPath
    $run.PassThru = $true
    $run.Exit = $true
    $run.Throw = $true
}

function Set-NovaTestWorkflowTagFilter {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Mutates an in-memory configuration object only.')]
    param(
        [Parameter(Mandatory)][object]$PesterConfig,
        [Parameter(Mandatory)][hashtable]$TestOption
    )

    $PesterConfig.Filter.Tag = Get-NovaTestOptionValue -TestOption $TestOption -Name TagFilter
    $PesterConfig.Filter.ExcludeTag = Get-NovaTestOptionValue -TestOption $TestOption -Name ExcludeTagFilter
}

function Get-NovaTestWorkflowExecutionOption {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][hashtable]$TestOption,
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    return @{
        PesterConfigurationOverride = Get-NovaTestOptionValue -TestOption $TestOption -Name PesterConfigurationOverride
        ProjectRoot = $ProjectInfo.ProjectRoot
        OutputVerbosity = Get-NovaTestOptionValue -TestOption $TestOption -Name OutputVerbosity
        OutputRenderMode = Get-NovaTestOptionValue -TestOption $TestOption -Name OutputRenderMode
    }
}

function New-NovaTestWorkflowContextObject {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds an in-memory object only.')]
    param(
        [Parameter(Mandatory)][hashtable]$Part,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RunPath
    )

    $properties = Get-NovaTestWorkflowContextSettingProperty -Part $Part
    $resultProperties = Get-NovaTestWorkflowContextResultProperty -Part $Part -RunPath $RunPath
    foreach ($key in $resultProperties.Keys) {
        $properties[$key] = $resultProperties[$key]
    }

    return [pscustomobject]$properties
}

function Get-NovaTestWorkflowContextSettingProperty {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][hashtable]$Part)

    $workflowProfile = $Part.WorkflowProfile

    return [ordered]@{
        BuildRequested = $workflowProfile.BuildRequested
        CommandName = $workflowProfile.CommandName
        OverrideWarningRequested = $Part.BoundParameters.ContainsKey('OverrideWarning') -and [bool]$Part.BoundParameters.OverrideWarning
        ProjectInfo = $Part.ProjectInfo
        PesterModuleSpecification = $Part.PesterModuleSpecification
        PesterSettings = Get-NovaTestWorkflowPesterConfiguration -ProjectPesterSettings $Part.ProjectInfo.Pester -CoverageEnabled:$workflowProfile.CoverageEnabled
        PesterConfig = $Part.PesterConfig
    }
}

function Get-NovaTestWorkflowContextResultProperty {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][hashtable]$Part,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RunPath
    )

    $workflowProfile = $Part.WorkflowProfile
    $testResultPath = Get-NovaPesterTestResultPath -ProjectRoot $Part.ProjectInfo.ProjectRoot -FileName $workflowProfile.TestResultFileName
    $discovery = Get-NovaDiscoveredTestPathState -RunPath $RunPath -ProjectInfo $Part.ProjectInfo -WorkflowProfile $workflowProfile
    $result = Get-NovaTestWorkflowResultPathProperty -TestResultPath $testResultPath -Discovery $discovery
    $result.WorkflowParams = Get-NovaShouldProcessForwardingParameter -WhatIfEnabled:($Part.BoundParameters.ContainsKey('WhatIf') -and [bool]$Part.BoundParameters.WhatIf)
    $result.Operation = Get-NovaTestWorkflowOperation -TestMode $workflowProfile.Mode

    return Add-NovaTestWorkflowResultWriter -Result $result
}

function Get-NovaTestWorkflowResultPathProperty {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][string]$TestResultPath,
        [Parameter(Mandatory)][pscustomobject]$Discovery
    )

    return [ordered]@{
        TestResultPath = $TestResultPath
        TestResultDirectory = Split-Path -Parent $TestResultPath
        TestsDiscovered = $Discovery.HasDiscoveredTests
        TestDiscoveryMessageLines = $Discovery.MessageLines
        Target = $TestResultPath
    }
}

function Add-NovaTestWorkflowResultWriter {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][System.Collections.Specialized.OrderedDictionary]$Result)

    $Result.TestResultArtifactWriter = Get-Command -Name Write-NovaPesterTestResultArtifact -CommandType Function -ErrorAction Stop
    $Result.TestResultReportWriter = Get-Command -Name Write-NovaPesterTestResultReport -CommandType Function -ErrorAction Stop

    return $Result
}
