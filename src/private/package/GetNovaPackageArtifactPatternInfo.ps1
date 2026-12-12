function Get-NovaPackageArtifactPatternInfo {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $pattern = "$( Get-NovaPackageSettingValue -InputObject $ProjectInfo.Package -Name 'FileNamePattern' )".Trim()
    if ([string]::IsNullOrWhiteSpace($pattern)) {
        $pattern = "$( Get-NovaPackageSettingValue -InputObject $ProjectInfo.Package -Name 'Id' )".Trim() + '*'
    }

    $explicitPackageType = $pattern -match '(?i)(\.nupkg|\.zip)$' ? (ConvertTo-NovaPackageType -Type $Matches[1]) : $null
    return [pscustomobject]@{Pattern = $pattern; ExplicitPackageType = $explicitPackageType}
}
