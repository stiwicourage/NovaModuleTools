# Calls the version workflow directly: Update-NovaModuleVersion -ContinuousIntegration would swap the module session mid-release.
function Invoke-NovaReleaseVersionUpdate
{
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$VersionParams
    )

    $whatIfEnabled = $VersionParams.ContainsKey('WhatIf') -and [bool]$VersionParams.WhatIf
    $context = Get-NovaVersionUpdateWorkflowContext -ProjectRoot (Get-NovaReleaseVersionUpdateRoot -VersionParams $VersionParams) -PreviewRelease:($VersionParams.ContainsKey('Preview')) -ContinuousIntegrationRequested:($VersionParams.ContainsKey('ContinuousIntegration')) -OverrideWarningRequested:($VersionParams.ContainsKey('OverrideWarning'))

    return Complete-NovaModuleVersionUpdate -WorkflowContext $context -ShouldRun:(-not $whatIfEnabled) -WhatIfEnabled:$whatIfEnabled
}

function Get-NovaReleaseVersionUpdateRoot
{
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][hashtable]$VersionParams
    )

    $path = (Get-Location).Path
    if ( $VersionParams.ContainsKey('Path'))
    {
        $path = $VersionParams.Path
    }

    return (Resolve-Path -LiteralPath $path).Path
}
