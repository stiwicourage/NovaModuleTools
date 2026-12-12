function Get-NovaProjectPackageOutputDirectorySettingsTable {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Output directory settings is the domain term represented by this helper.')]
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$PackageSettings)

    $outputDirectoryValue = $PackageSettings.Contains('OutputDirectory') ? $PackageSettings['OutputDirectory'] : $null

    if ($outputDirectoryValue -is [System.Collections.IDictionary]) {
        return [ordered]@{} + $outputDirectoryValue
    }

    return [ordered]@{
        Path = $outputDirectoryValue
    }
}
