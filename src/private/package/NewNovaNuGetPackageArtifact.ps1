function Write-NovaNuGetPackageEntry {
    [CmdletBinding()]
    [OutputType([void])]
    param([Parameter(Mandatory)]$Archive, [Parameter(Mandatory)][pscustomobject]$PackageMetadata, [Parameter(Mandatory)][object[]]$FileEntries, [Parameter(Mandatory)][string]$CorePropertiesPath)

    $nuspecFileName = "$( $PackageMetadata.Id ).nuspec"
    Add-NovaZipTextEntry -Archive $Archive -EntryPath '_rels/.rels' -Content (New-NovaPackageRelationshipsXml -NuspecFileName $nuspecFileName -CorePropertiesPath $CorePropertiesPath)
    Add-NovaZipTextEntry -Archive $Archive -EntryPath $nuspecFileName -Content (New-NovaPackageNuspecXml -PackageMetadata $PackageMetadata)
    Add-NovaZipTextEntry -Archive $Archive -EntryPath '[Content_Types].xml' -Content (New-NovaPackageContentTypesXml -FileEntries $FileEntries)
    Add-NovaZipTextEntry -Archive $Archive -EntryPath $CorePropertiesPath -Content (New-NovaPackageCorePropertiesXml -PackageMetadata $PackageMetadata)
    $FileEntries | ForEach-Object {Add-NovaZipFileEntry -Archive $Archive -EntryPath $_.PackagePath -SourcePath $_.SourcePath}
}

function New-NovaNuGetPackageArtifact {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'New-NovaModulePackage performs the user-facing ShouldProcess confirmation before calling this internal writer.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][pscustomobject]$PackageMetadata)

    $fileEntries = Get-NovaPackageContentItemList -ProjectInfo $ProjectInfo -PackageMetadata $PackageMetadata
    $corePropertiesPath = "package/services/metadata/core-properties/$([System.Guid]::NewGuid().ToString('N') ).psmdcp"

    Invoke-NovaPackageArchiveCreation -PackagePath $PackageMetadata.PackagePath -EntryWriter {
        param($Archive)

        Write-NovaNuGetPackageEntry -Archive $Archive -PackageMetadata $PackageMetadata -FileEntries $fileEntries -CorePropertiesPath $corePropertiesPath
    }
}
