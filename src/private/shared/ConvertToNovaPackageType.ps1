function ConvertTo-NovaPackageType {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Type)

    $typeByAlias = @{'nuget' = 'NuGet'; '.nupkg' = 'NuGet'; 'zip' = 'Zip'; '.zip' = 'Zip'}
    $alias = $Type.Trim().ToLowerInvariant()
    if ($typeByAlias.ContainsKey($alias)) {
        return $typeByAlias[$alias]
    }

    Stop-NovaOperation -Message "Unsupported Package.Types value: $Type. Supported values: NuGet, Zip, .nupkg, .zip." -ErrorId 'Nova.Configuration.UnsupportedPackageType' -Category InvalidData -TargetObject $Type
}
