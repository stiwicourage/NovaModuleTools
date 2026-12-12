function Get-NovaTestWorkflowOperation {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][string]$TestMode
    )

    if ($TestMode -eq 'BuildValidation') {
        return 'Build project, run build-validation integration tests, and write test results'
    }

    return 'Run unit tests and write test results'
}
