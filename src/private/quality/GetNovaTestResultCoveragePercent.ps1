function Get-NovaTestResultCoveragePercent {
    [CmdletBinding()]
    [OutputType([double])]
    param(
        [AllowNull()][object]$TestResult
    )

    $codeCoverage = Get-NovaPropertyValue -InputObject $TestResult -Name 'CodeCoverage'
    $coveragePercent = Get-NovaPropertyValue -InputObject $codeCoverage -Name 'CoveragePercent'
    if ($null -eq $coveragePercent -or [string]::IsNullOrWhiteSpace([string]$coveragePercent)) {
        return $null
    }

    return [double]$coveragePercent
}
