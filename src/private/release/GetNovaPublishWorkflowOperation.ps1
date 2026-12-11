function Get-NovaPublishWorkflowOperation {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][bool]$IsLocal,
        [switch]$Release,
        [switch]$SkipTestsRequested
    )

    $validationText = $SkipTestsRequested ? 'build and publish' : 'build, test, and publish'
    $publishText = $SkipTestsRequested ? 'skip tests, and publish' : 'test, and publish'
    $workflowText = $Release ? "Run Nova release workflow ($validationText)" : "Build, $publishText Nova module"
    $destinationText = $IsLocal ? 'local directory' : 'repository'

    return "$workflowText to $destinationText"
}
