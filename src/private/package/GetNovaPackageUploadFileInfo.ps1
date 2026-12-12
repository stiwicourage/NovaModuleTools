function Get-NovaPackageUploadFileInfo {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$PackageType, [Parameter(Mandatory)][string]$PackagePath, [string]$PackageFileName)

    $resolvedPackageFileName = [string]::IsNullOrWhiteSpace($PackageFileName) ? [System.IO.Path]::GetFileName($PackagePath) : $PackageFileName
    return [pscustomobject]@{Type = $PackageType; PackagePath = $PackagePath; PackageFileName = $resolvedPackageFileName}
}
