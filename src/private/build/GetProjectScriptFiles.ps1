function Get-ProjectScriptFile {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $recurse = [bool]$ProjectInfo.BuildRecursiveFolders
    $root = $ProjectInfo.ProjectRoot
    $directoryList = @(
        @{Directory = $ProjectInfo.ClassesDir; Recurse = $recurse}
        @{Directory = $ProjectInfo.PublicDir; Recurse = $false}
        @{Directory = $ProjectInfo.PrivateDir; Recurse = $recurse}
    )

    return @($directoryList | ForEach-Object {Get-OrderedScriptFileForDirectory -Directory $_.Directory -ProjectRoot $root -Recurse:$_.Recurse})
}
