function Get-NovaDiscoveredTestPathState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RunPath,
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][pscustomobject]$WorkflowProfile
    )

    $hasDiscoveredTests = $WorkflowProfile.Mode -ne 'BuildValidation' -or $RunPath.Count -gt 0

    return [pscustomobject]@{
        HasDiscoveredTests = $hasDiscoveredTests
        MessageLines = @(if (-not $hasDiscoveredTests) {Get-NovaMissingBuildValidationTestMessageLine -ProjectInfo $ProjectInfo -WorkflowProfile $WorkflowProfile})
    }
}

function Get-NovaMissingBuildValidationTestMessageLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][pscustomobject]$WorkflowProfile
    )

    $expectedPath = Join-Path $ProjectInfo.TestsDir 'public/Get-CommandName.Integration.Tests.ps1'

    return @(
        "No build-validation integration tests matching '$($WorkflowProfile.IncludePattern)' were discovered for $( $ProjectInfo.ProjectName )."
        "Test-NovaBuild expects build-validation tests under the tests folder, for example $expectedPath."
        'Add at least one *.Integration.Tests.ps1 file, then rerun Test-NovaBuild.'
        'Use Invoke-NovaTest for unit tests and Test-NovaBuild for build-validation integration tests.'
    )
}
