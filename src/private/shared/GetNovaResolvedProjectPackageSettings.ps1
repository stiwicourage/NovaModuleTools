function Add-NovaPackageIdentityDefault {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$PackageSettings, [Parameter(Mandatory)][hashtable]$ProjectData, [Parameter(Mandatory)][hashtable]$ManifestSettings)

    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Id' -Value $ProjectData['ProjectName'] -TreatWhitespaceAsMissing
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'PackageFileName' -Value "$( $PackageSettings['Id'] ).$( $ProjectData['Version'] ).nupkg" -TreatWhitespaceAsMissing
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'AddVersionToFileName' -Value $false
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'FileNamePattern' -Value "$( $PackageSettings['Id'] )*" -TreatWhitespaceAsMissing
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Authors' -Value $ManifestSettings['Author']
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Description' -Value $ProjectData['Description'] -TreatWhitespaceAsMissing
}

function Add-NovaPackageUploadDefault {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$PackageSettings)

    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Latest' -Value 'never'
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Repositories' -Value @()
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Headers' -Value ([ordered]@{})
    Set-NovaPackageSettingDefault -PackageSettings $PackageSettings -Name 'Auth' -Value ([ordered]@{})
}

function Get-NovaResolvedProjectPackageSettings {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Package settings is the domain term represented by this resolver.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$ProjectData, [Parameter(Mandatory)][hashtable]$ManifestSettings, [Parameter(Mandatory)][string]$ProjectRoot)

    $packageSettings = Get-NovaProjectPackageSettingsTable -ProjectData $ProjectData
    $packageSettings['Types'] = @(Get-NovaResolvedProjectPackageTypeList -PackageSettings $packageSettings)
    $packageSettings['OutputDirectory'] = Get-NovaResolvedProjectPackageOutputDirectorySettings -PackageSettings $packageSettings -ProjectRoot $ProjectRoot
    Add-NovaPackageIdentityDefault -PackageSettings $packageSettings -ProjectData $ProjectData -ManifestSettings $ManifestSettings
    Add-NovaPackageUploadDefault -PackageSettings $packageSettings

    Complete-NovaPackageSettingValue -PackageSettings $packageSettings
    return $packageSettings
}

function Complete-NovaPackageSettingValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$PackageSettings)

    $PackageSettings['Latest'] = ConvertTo-NovaPackageLatestPolicy -Value $PackageSettings['Latest']
    $PackageSettings['AddVersionToFileName'] = [bool]$PackageSettings['AddVersionToFileName']
    $PackageSettings['Repositories'] = @($PackageSettings['Repositories'])
    $PackageSettings['Headers'] = [ordered]@{} + $PackageSettings['Headers']
    $PackageSettings['Auth'] = [ordered]@{} + $PackageSettings['Auth']
}

function ConvertTo-NovaPackageLatestPolicy {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()]$Value)

    if ($Value -is [bool]) {
        Stop-NovaOperation -Message "true/false is no longer a valid Package.Latest value. Use 'always' or 'never' instead." -ErrorId 'Nova.Validation.InvalidPackageLatestPolicy' -Category InvalidData -TargetObject $Value
    }

    $policy = "$Value".Trim().ToLowerInvariant()
    if ($policy -in @('', 'never', 'stable', 'always')) {
        return [string]::IsNullOrEmpty($policy) ? 'never' : $policy
    }

    Stop-NovaOperation -Message "Invalid project.json Package.Latest value: $Value. Use one of: 'never', 'stable', 'always'." -ErrorId 'Nova.Validation.InvalidPackageLatestPolicy' -Category InvalidData -TargetObject $Value
}
