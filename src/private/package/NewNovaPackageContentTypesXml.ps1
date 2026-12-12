function Get-NovaPackageContentTypeDefaultMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][pscustomobject[]]$FileEntries)

    $defaultMap = [ordered]@{
        rels = 'application/vnd.openxmlformats-package.relationships+xml'
        psmdcp = 'application/vnd.openxmlformats-package.core-properties+xml'
        nuspec = 'application/octet'
    }
    foreach ($extension in @($FileEntries | ForEach-Object {[System.IO.Path]::GetExtension($_.PackagePath)} | Where-Object {-not [string]::IsNullOrWhiteSpace($_)})) {
        $defaultMap[$extension.TrimStart('.').ToLowerInvariant()] = 'application/octet'
    }

    return $defaultMap
}

function Get-NovaPackageContentTypeOverrideList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject[]]$FileEntries)

    $extensionlessEntries = $FileEntries | Where-Object {[string]::IsNullOrWhiteSpace([System.IO.Path]::GetExtension($_.PackagePath))}
    return @($extensionlessEntries | ForEach-Object {"/$( $_.PackagePath )"} | Sort-Object -Unique)
}

function New-NovaPackageContentTypesXml {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only returns XML text and does not mutate external state.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject[]]$FileEntries)

    $defaultMap = Get-NovaPackageContentTypeDefaultMap -FileEntries $FileEntries
    $headerLines = @('<?xml version="1.0" encoding="utf-8"?>', '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">')
    $defaultLines = @($defaultMap.Keys | ForEach-Object {'  <Default Extension="{0}" ContentType="{1}" />' -f $_, $defaultMap[$_]})
    $overrideLines = @(Get-NovaPackageContentTypeOverrideList -FileEntries $FileEntries | ForEach-Object {'  <Override PartName="{0}" ContentType="application/octet" />' -f $_})
    return ($headerLines + $defaultLines + $overrideLines + '</Types>') -join [Environment]::NewLine
}
