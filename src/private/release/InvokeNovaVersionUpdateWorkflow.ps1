function Invoke-NovaVersionUpdateWorkflow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$ShouldRun,
        [switch]$WhatIfEnabled
    )

    $versionWriteResult = if ($ShouldRun) {Invoke-NovaVersionUpdateWrite -WorkflowContext $WorkflowContext}
    $wasApplied = Test-NovaVersionUpdateWasApplied -VersionWriteResult $versionWriteResult
    return Get-NovaVersionUpdateResult -WorkflowContext $WorkflowContext -Applied:$wasApplied -Previewed:$WhatIfEnabled -Cancelled:(-not ($ShouldRun -or $WhatIfEnabled))
}

function Test-NovaVersionUpdateWasApplied {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        $VersionWriteResult
    )

    return $null -ne $VersionWriteResult -and [bool]$VersionWriteResult.Applied
}

function Invoke-NovaVersionUpdateWrite {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $progressActivity = 'Updating Nova module version'
    try {
        return Invoke-NovaVersionUpdateWorkflowStep -Activity $progressActivity -Status (Get-NovaVersionUpdateApplyStatus -WorkflowContext $WorkflowContext) -PercentComplete 80 -Action {
            Set-NovaModuleVersion -ProjectInfo $WorkflowContext.ProjectInfo -Label (Get-NovaVersionUpdateEffectiveLabel -WorkflowContext $WorkflowContext) -PreviewRelease:$WorkflowContext.PreviewRelease -Confirm:$false
        }
    }
    finally {
        Write-Progress -Activity $progressActivity -Completed
    }
}

function Invoke-NovaVersionUpdateWorkflowStep {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Activity,
        [Parameter(Mandatory)][string]$Status,
        [Parameter(Mandatory)][int]$PercentComplete,
        [Parameter(Mandatory)][scriptblock]$Action
    )

    Write-Progress -Activity $Activity -Status $Status -PercentComplete $PercentComplete
    return & $Action
}

function Get-NovaVersionUpdateApplyStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $target = Get-NovaVersionUpdateTarget -WorkflowContext $WorkflowContext
    return "Writing version $( $WorkflowContext.NewVersion ) to $target"
}

function Get-NovaVersionUpdateEffectiveLabel {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $effectiveLabel = Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name 'EffectiveLabel'
    if (-not [string]::IsNullOrWhiteSpace($effectiveLabel)) {
        return $effectiveLabel
    }

    return Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name 'Label'
}

function Get-NovaVersionUpdateResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [switch]$Applied,
        [switch]$Previewed,
        [switch]$Cancelled
    )

    $result = Get-NovaVersionUpdateResultDescriptor -WorkflowContext $WorkflowContext
    $result.Applied = [bool]$Applied
    $result.Previewed = [bool]$Previewed
    $result.Cancelled = [bool]$Cancelled
    return [pscustomobject]$result
}

function Get-NovaVersionUpdateResultDescriptor {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][pscustomobject]$WorkflowContext)

    $result = [ordered]@{}
    foreach ($name in 'PreviousVersion', 'NewVersion', 'Label') {
        $result[$name] = Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name $name
    }

    $result.EffectiveLabel = Get-NovaVersionUpdateEffectiveLabel -WorkflowContext $WorkflowContext
    $result.AdvisoryMessage = Get-NovaVersionUpdateAdvisoryMessage -WorkflowContext $WorkflowContext
    $result.CommitCount = Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name 'CommitCount'
    $result.ProjectFile = Get-NovaVersionUpdateProjectFile -WorkflowContext $WorkflowContext
    $result.Target = Get-NovaVersionUpdateTarget -WorkflowContext $WorkflowContext
    return $result
}

function Get-NovaVersionUpdateAdvisoryMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    return Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name 'AdvisoryMessage'
}

function Get-NovaVersionUpdateProjectFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $projectInfo = Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name 'ProjectInfo'
    if ($null -eq $projectInfo) {
        return $null
    }

    $projectFileProperty = $projectInfo.PSObject.Properties['ProjectJSON']
    if ($null -eq $projectFileProperty) {
        return $null
    }

    return $projectFileProperty.Value
}

function Get-NovaVersionUpdateTarget {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $projectFile = Get-NovaVersionUpdateProjectFile -WorkflowContext $WorkflowContext
    if (-not [string]::IsNullOrWhiteSpace($projectFile)) {
        return [System.IO.Path]::GetFileName($projectFile)
    }

    return Get-NovaVersionUpdateWorkflowPropertyValue -WorkflowContext $WorkflowContext -Name 'Target'
}

function Get-NovaVersionUpdateWorkflowPropertyValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext,
        [Parameter(Mandatory)][string]$Name
    )

    $property = $WorkflowContext.PSObject.Properties[$Name]
    if ($null -eq $property) {
        return $null
    }

    return $property.Value
}
