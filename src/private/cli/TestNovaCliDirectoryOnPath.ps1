function Test-NovaCliDirectoryOnPath {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$Directory)

    $resolvedDirectory = [System.IO.Path]::GetFullPath($Directory)
    $pathValue = Get-NovaEnvironmentVariableValue -Name 'PATH'
    $entries = @($pathValue -split [regex]::Escape([string][System.IO.Path]::PathSeparator))
    $match = $entries | Where-Object {-not [string]::IsNullOrWhiteSpace($_) -and [System.IO.Path]::GetFullPath($_) -eq $resolvedDirectory} | Select-Object -First 1

    return $null -ne $match
}
