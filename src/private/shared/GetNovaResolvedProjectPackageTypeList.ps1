function Get-NovaResolvedProjectPackageTypeList {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Package type list is the domain term represented by this resolver.')]
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$PackageSettings)

    $typeValues = @($PackageSettings['Types'] | Where-Object {-not [string]::IsNullOrWhiteSpace("$_")})
    $resolvedTypeList = @($typeValues | ForEach-Object {ConvertTo-NovaPackageType -Type "$_"} | Select-Object -Unique)
    return $resolvedTypeList.Count -eq 0 ? @('NuGet') : $resolvedTypeList
}
