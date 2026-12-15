function Get-NovaBuildCommandParameterMap {
    param(
        [hashtable]$WorkflowParams,
        [switch]$OverrideWarningRequested
    )

    $map = @{} + $WorkflowParams
    if ($OverrideWarningRequested) {
        $map.OverrideWarning = $true
    }

    return $map
}

function Invoke-NovaBuild {
    param()

    $script:buildCalls += 1
}

function Invoke-NovaTest {
    param()

    $script:unitTestCalls += 1
}

function Test-NovaBuild {
    param()

    $script:integrationTestCalls += 1
}

function Get-NovaVersionUpdateWorkflowContext
{
    param($ProjectRoot, [switch]$PreviewRelease, [switch]$ContinuousIntegrationRequested, [switch]$OverrideWarningRequested)
}

function Complete-NovaModuleVersionUpdate
{
    param($WorkflowContext, [switch]$ShouldRun, [switch]$WhatIfEnabled)

    $script:versionCalls += 1
    return [pscustomobject]@{Version = '1.0.0'}
}

function Get-NovaBuiltModuleCiRestoreAction
{
    param($ProjectInfo)

    return { $script:restoreCalls += 1 }
}

function Write-Message {
    param(
        [string]$Text,
        [string]$color
    )
}

function Write-Progress {
    param(
        $Activity,
        $Status,
        $PercentComplete,
        [switch]$Completed
    )
}
