function Get-NovaPackageNuspecElementMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    return [ordered]@{
        id = $PackageMetadata.Id
        version = $PackageMetadata.Version
        authors = @($PackageMetadata.Authors) -join ', '
        description = $PackageMetadata.Description
        projectUrl = $PackageMetadata.ProjectUrl
        releaseNotes = $PackageMetadata.ReleaseNotes
        licenseUrl = $PackageMetadata.LicenseUrl
        tags = @($PackageMetadata.Tags) -join ' '
    }
}

function Get-NovaPackageNuspecMetadataLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    $elementMap = Get-NovaPackageNuspecElementMap -PackageMetadata $PackageMetadata
    $elementLines = @($elementMap.Keys | ForEach-Object {Get-NovaPackageMetadataElement -Name $_ -Value $elementMap[$_]})
    return @('  <metadata>') + @($elementLines | Where-Object {$null -ne $_}) + '  </metadata>'
}

function New-NovaPackageNuspecXml {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only returns XML text and does not mutate external state.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    return @(
        '<?xml version="1.0" encoding="utf-8"?>'
        '<package xmlns="http://schemas.microsoft.com/packaging/2012/06/nuspec.xsd">'
        (Get-NovaPackageNuspecMetadataLine -PackageMetadata $PackageMetadata)
        '</package>'
    ) -join [Environment]::NewLine
}
