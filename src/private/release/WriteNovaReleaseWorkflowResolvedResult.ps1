function Get-NovaReleaseWorkflowOutput
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result,
        [AllowNull()][object]$VersionResult,
        [switch]$ShouldRestoreBuiltModule
    )

    $resolvedVersion = Get-NovaReleaseWorkflowResultVersion -VersionResult $VersionResult
    return [pscustomobject]@{
        StatusMessage = Get-NovaReleaseWorkflowStatusMessage -ProjectInfo $Result.ProjectInfo -Version $resolvedVersion -WhatIfEnabled:$Result.WhatIfEnabled
        DetailLine = @(Get-NovaReleaseWorkflowDetailLine -Result $Result -ShouldRestoreBuiltModule:$ShouldRestoreBuiltModule)
    }
}

function Write-NovaReleaseWorkflowResolvedResult
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Output,
        [Parameter(Mandatory)][scriptblock]$MessageWriter
    )

    & $MessageWriter $Output.StatusMessage -color Green
    foreach ($line in $Output.DetailLine)
    {
        & $MessageWriter $line
    }
}

function Get-NovaReleaseWorkflowDetailLine {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result,
        [switch]$ShouldRestoreBuiltModule
    )

    $lines = @("Publish target: $( $Result.PublishTarget )")
    if ($Result.SkipTestsRequested) {
        $lines += 'Pre-release tests were skipped for this run.'
    }

    if ($ShouldRestoreBuiltModule) {
        $lines += 'The freshly built dist module is loaded again for later commands in this session.'
    }

    return @($lines) + @($Result.NextStepLines)
}

function Get-NovaReleaseWorkflowResultVersion {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$VersionResult
    )

    if ($null -eq $VersionResult) {
        return $null
    }

    foreach ($name in 'NewVersion', 'Version') {
        if ($VersionResult.PSObject.Properties.Name -contains $name) {
            return $VersionResult.$name
        }
    }

    return $null
}
