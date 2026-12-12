function Add-NovaZipFileEntry {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.IO.Compression.ZipArchive]$Archive, [Parameter(Mandatory)][string]$EntryPath, [Parameter(Mandatory)][string]$SourcePath)

    $entryStream = $Archive.CreateEntry($EntryPath, [System.IO.Compression.CompressionLevel]::Optimal).Open()
    $sourceStream = [System.IO.File]::OpenRead($SourcePath)
    try {
        $sourceStream.CopyTo($entryStream)
    } finally {
        $sourceStream.Dispose()
        $entryStream.Dispose()
    }
}
