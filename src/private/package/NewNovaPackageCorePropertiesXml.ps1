function Get-NovaPackageCorePropertyValueMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    $values = @{
        creator = @($PackageMetadata.Authors) -join ', '
        description = $PackageMetadata.Description
        identifier = $PackageMetadata.Id
        version = $PackageMetadata.Version
        keywords = @($PackageMetadata.Tags) -join ' '
    }
    $escaped = @{}
    $values.Keys | ForEach-Object {$escaped[$_] = [System.Security.SecurityElement]::Escape($values[$_])}
    return $escaped
}

function Get-NovaPackageCorePropertyLine {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][hashtable]$Value)

    return @(
        "  <dc:creator>$($Value.creator)</dc:creator>"
        "  <dc:description>$($Value.description)</dc:description>"
        "  <dc:identifier>$($Value.identifier)</dc:identifier>"
        "  <version>$($Value.version)</version>"
        "  <keywords>$($Value.keywords)</keywords>"
    )
}

function New-NovaPackageCorePropertiesXml {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only returns XML text and does not mutate external state.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    return @(
        '<?xml version="1.0" encoding="utf-8"?>'
        '<coreProperties xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns="http://schemas.openxmlformats.org/package/2006/metadata/core-properties">'
        Get-NovaPackageCorePropertyLine -Value (Get-NovaPackageCorePropertyValueMap -PackageMetadata $PackageMetadata)
        '  <lastModifiedBy>NovaModuleTools</lastModifiedBy>'
        '</coreProperties>'
    ) -join [Environment]::NewLine
}
