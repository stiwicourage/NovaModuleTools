function Write-NovaPublishWorkflowResolvedResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result,
        [Parameter(Mandatory)][scriptblock]$MessageWriter,
        [switch]$ImportedLocalModule,
        [switch]$RestoredBuiltModule
    )

    & $MessageWriter $Result.StatusMessage -color Green
    & $MessageWriter "Publish target: $( $Result.PublishTarget )"
    $optionalLines = @(Get-NovaPublishWorkflowOptionalMessageLine -Result $Result -ImportedLocalModule:$ImportedLocalModule -RestoredBuiltModule:$RestoredBuiltModule)
    foreach ($line in $optionalLines + $Result.NextStepLines) {
        & $MessageWriter $line
    }
}

function Test-NovaPublishWorkflowLocalModuleLoaded {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result,
        [switch]$ImportedLocalModule
    )

    return $ImportedLocalModule -and -not [string]::IsNullOrWhiteSpace($Result.LocalManifestPath)
}

function Get-NovaPublishWorkflowSkipTestsLine {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    if ($Result.SkipTestsRequested) {
        return 'Pre-publish tests were skipped for this run.'
    }
}

function Get-NovaPublishWorkflowOptionalMessageLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result,
        [switch]$ImportedLocalModule,
        [switch]$RestoredBuiltModule
    )

    return @(
        Get-NovaPublishWorkflowSkipTestsLine -Result $Result
        if (Test-NovaPublishWorkflowLocalModuleLoaded -Result $Result -ImportedLocalModule:$ImportedLocalModule) { "The published local module is loaded from $( $Result.LocalManifestPath )." }
        if ($RestoredBuiltModule) { 'The freshly built dist module is loaded again for later commands in this session.' }
    )
}
