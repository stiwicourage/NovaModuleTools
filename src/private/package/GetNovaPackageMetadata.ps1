function Resolve-NovaPackageMetadataType {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [string]$PackageType)

    $packageSettings = $ProjectInfo.Package
    $configuredPackageTypes = $packageSettings -is [System.Collections.IDictionary] ? @($packageSettings['Types']) : @($packageSettings.Types)
    $defaultPackageType = "$( @($configuredPackageTypes | Where-Object {$_} | Select-Object -First 1) )"
    $typeValue = [string]::IsNullOrWhiteSpace($PackageType) ? $defaultPackageType : $PackageType
    return [string]::IsNullOrWhiteSpace($typeValue) ? 'NuGet' : (ConvertTo-NovaPackageType -Type $typeValue)
}

function Get-NovaPackageManifestText {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][object]$Manifest, [Parameter(Mandatory)][string]$Name)

    return "$( Get-NovaManifestValue -Manifest $Manifest -Name $Name )".Trim()
}

function Get-NovaPackageMetadataIdentity {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][string]$PackageType, [Parameter(Mandatory)][string]$PackageId, [switch]$Latest)

    $tags = @(@(Get-NovaManifestValue -Manifest $ProjectInfo.Manifest -Name 'Tags') | Where-Object {-not [string]::IsNullOrWhiteSpace("$_")})
    return [ordered]@{
        Type = $PackageType
        Latest = [bool]$Latest
        Id = $PackageId
        Version = "$( $ProjectInfo.Version )".Trim()
        Authors = Get-NovaPackageAuthorList -AuthorValue $ProjectInfo.Package.Authors
        Description = "$( $ProjectInfo.Package.Description )".Trim()
        Tags = $tags
    }
}

function Get-NovaPackageMetadataLink {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][object]$Manifest)

    return [ordered]@{
        ProjectUrl = Get-NovaPackageManifestText -Manifest $Manifest -Name 'ProjectUri'
        ReleaseNotes = Get-NovaPackageManifestText -Manifest $Manifest -Name 'ReleaseNotes'
        LicenseUrl = Get-NovaPackageManifestText -Manifest $Manifest -Name 'LicenseUri'
    }
}

function Get-NovaPackageMetadataLocation {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][string]$PackageId, [Parameter(Mandatory)][string]$PackageType, [switch]$Latest)

    $packageFileName = Get-NovaPackageFileName -ProjectInfo $ProjectInfo -PackageId $PackageId -PackageType $PackageType -Latest:$Latest
    $outputDirectory = Get-NovaPackageOutputDirectory -ProjectInfo $ProjectInfo
    return [ordered]@{
        PackageFileName = $packageFileName
        OutputDirectory = $outputDirectory
        CleanOutputDirectory = [bool]$ProjectInfo.Package.OutputDirectory.Clean
        PackagePath = [System.IO.Path]::Join($outputDirectory, $packageFileName)
        ContentRoot = $PackageType -eq 'Zip' ? "$( $ProjectInfo.ProjectName )" : "content/$( $ProjectInfo.ProjectName )"
    }
}

function Get-NovaPackageMetadata {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Package metadata is the established domain term returned by this helper.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [string]$PackageType, [switch]$Latest)

    $resolvedType = Resolve-NovaPackageMetadataType -ProjectInfo $ProjectInfo -PackageType $PackageType
    $packageId = "$( $ProjectInfo.Package.Id )".Trim()
    $identity = Get-NovaPackageMetadataIdentity -ProjectInfo $ProjectInfo -PackageType $resolvedType -PackageId $packageId -Latest:$Latest
    $location = Get-NovaPackageMetadataLocation -ProjectInfo $ProjectInfo -PackageId $packageId -PackageType $resolvedType -Latest:$Latest
    return [pscustomobject]($identity + (Get-NovaPackageMetadataLink -Manifest $ProjectInfo.Manifest) + $location)
}
