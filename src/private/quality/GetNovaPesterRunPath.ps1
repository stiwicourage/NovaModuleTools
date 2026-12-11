function Get-NovaPesterRunPath {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][object]$ProjectInfo, [string]$IncludePattern = '*.Tests.ps1', [string[]]$ExcludePattern = @())

    $testFile = Get-ChildItem -LiteralPath $ProjectInfo.TestsDir -File -Filter $IncludePattern -Recurse:$ProjectInfo.BuildRecursiveFolders
    $testPath = $testFile | Sort-Object -Property FullName | ForEach-Object -Process { $_.FullName }

    return @($testPath | Where-Object -FilterScript {-not (Test-NovaPesterExcludedTestPath -TestPath $_ -ExcludePattern $ExcludePattern)})
}

function Test-NovaPesterExcludedTestPath {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$TestPath, [AllowEmptyCollection()][string[]]$ExcludePattern)

    $testFileName = [System.IO.Path]::GetFileName($TestPath)
    $wildcardPattern = @($ExcludePattern | ForEach-Object -Process {[System.Management.Automation.WildcardPattern]::new($_, [System.Management.Automation.WildcardOptions]::IgnoreCase)})

    return $null -ne ($wildcardPattern | Where-Object -FilterScript {$_.IsMatch($testFileName) -or $_.IsMatch($TestPath)} | Select-Object -First 1)
}
