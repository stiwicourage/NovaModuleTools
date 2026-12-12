function Resolve-NovaPackageUploadTypeList {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Package upload type list is the domain term represented by this helper.')]
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [string[]]$PackageType
    )

    $patternInfo = Get-NovaPackageArtifactPatternInfo -ProjectInfo $ProjectInfo
    $requestedTypeList = @($PackageType | Where-Object {-not [string]::IsNullOrWhiteSpace("$_")})
    if ($requestedTypeList.Count -gt 0) {
        return @(Resolve-NovaRequestedPackageUploadTypeList -RequestedTypeList $requestedTypeList -PatternInfo $patternInfo)
    }

    return @(Get-NovaPackageUploadFallbackTypeList -ProjectInfo $ProjectInfo -PatternInfo $patternInfo)
}

function Get-NovaPackageUploadFallbackTypeList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][pscustomobject]$PatternInfo)

    if ($null -ne $PatternInfo.ExplicitPackageType) {
        return @($PatternInfo.ExplicitPackageType)
    }

    return @(@(Get-NovaPackageMetadataList -ProjectInfo $ProjectInfo).Type | Select-Object -Unique)
}

function Resolve-NovaRequestedPackageUploadTypeList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][string[]]$RequestedTypeList, [Parameter(Mandatory)][pscustomobject]$PatternInfo)

    $resolvedTypeList = @($RequestedTypeList | ForEach-Object {ConvertTo-NovaPackageType -Type $_} | Select-Object -Unique)
    if ($null -eq $PatternInfo.ExplicitPackageType) {
        return $resolvedTypeList
    }

    $matchingRequestedTypeList = @($resolvedTypeList | Where-Object {$_ -eq $PatternInfo.ExplicitPackageType})
    if ($matchingRequestedTypeList.Count -gt 0) {
        return $matchingRequestedTypeList
    }

    Stop-NovaOperation -Message "Package.FileNamePattern '$( $PatternInfo.Pattern )' resolves to type '$( $PatternInfo.ExplicitPackageType )', but requested PackageType values are: $( $resolvedTypeList -join ', ' )." -ErrorId 'Nova.Validation.PackageUploadPatternConflict' -Category InvalidArgument -TargetObject $PatternInfo.Pattern
}
