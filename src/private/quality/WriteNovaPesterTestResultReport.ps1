function Write-NovaPesterTestResultReport {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$TestResult, [Parameter(Mandatory)][string]$OutputPath, [string]$TestSuiteName = 'NovaModuleTools')

    $counts = Get-NovaPesterTestResultCount -Test @($TestResult.Tests)
    $report = Get-NovaPesterTestResultReportXml -Count $counts -TestSuiteName $TestSuiteName

    Set-Content -LiteralPath $OutputPath -Value $report -Encoding utf8
}

function Get-NovaPesterTestResultCount {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([AllowEmptyCollection()][object[]]$Test)

    $counts = [ordered]@{Total = $Test.Count}
    foreach ($result in 'Passed', 'Failed', 'Skipped', 'Inconclusive') {
        $counts[$result] = @($Test | Where-Object Result -eq $result).Count
    }

    return $counts
}

function Get-NovaPesterTestResultReportXml {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$Count, [Parameter(Mandatory)][string]$TestSuiteName)

    $isSuccess = $Count.Failed -eq 0
    $result = $isSuccess ? 'Success' : 'Failure'
    $success = $isSuccess ? 'True' : 'False'

    return @"
<?xml version="1.0" encoding="utf-8"?>
<test-results name="$TestSuiteName" total="$( $Count.Total )" errors="0" failures="$( $Count.Failed )" inconclusive="$( $Count.Inconclusive )" skipped="$( $Count.Skipped )">
  <test-suite name="$TestSuiteName" executed="True" result="$result" success="$success" total="$( $Count.Total )" passed="$( $Count.Passed )" failed="$( $Count.Failed )" inconclusive="$( $Count.Inconclusive )" skipped="$( $Count.Skipped )" />
</test-results>
"@
}
