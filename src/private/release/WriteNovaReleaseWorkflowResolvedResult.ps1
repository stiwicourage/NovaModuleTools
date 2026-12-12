function Write-NovaReleaseWorkflowResolvedResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result,
        [Parameter(Mandatory)][scriptblock]$MessageWriter,
        [AllowNull()][object]$VersionResult,
        [switch]$ShouldRestoreBuiltModule
    )

    $resolvedVersion = Get-NovaReleaseWorkflowResultVersion -VersionResult $VersionResult
    $statusMessage = Get-NovaReleaseWorkflowStatusMessage -ProjectInfo $Result.ProjectInfo -Version $resolvedVersion -WhatIfEnabled:$Result.WhatIfEnabled
    & $MessageWriter $statusMessage -color Green
    foreach ($line in Get-NovaReleaseWorkflowDetailLine -Result $Result -ShouldRestoreBuiltModule:$ShouldRestoreBuiltModule) {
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
