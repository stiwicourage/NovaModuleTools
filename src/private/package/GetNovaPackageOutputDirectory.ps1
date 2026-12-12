function Get-NovaPackageOutputDirectory {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $outputSetting = $ProjectInfo.Package.OutputDirectory
    $outputDirectory = ($outputSetting -is [string] ? "$outputSetting" : "$( $outputSetting.Path )").Trim()

    if ( [System.IO.Path]::IsPathRooted($outputDirectory)) {
        return $outputDirectory
    }

    return [System.IO.Path]::Join($ProjectInfo.ProjectRoot, $outputDirectory)
}
