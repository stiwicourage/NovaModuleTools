function Test-NovaPackageRepositoryName {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()]$Repository, [Parameter(Mandatory)][string]$Name)

    $repositoryName = "$( Get-NovaPackageSettingValue -InputObject $Repository -Name 'Name' )".Trim()
    return $repositoryName.Equals($Name, [System.StringComparison]::OrdinalIgnoreCase)
}

function Get-NovaPackageRepository {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [string]$Repository)

    if ([string]::IsNullOrWhiteSpace($Repository)) {
        return $null
    }

    $requestedRepository = $Repository.Trim()
    $repositoryList = @(Get-NovaPackageSettingValue -InputObject $ProjectInfo.Package -Name 'Repositories')
    $resolvedRepository = @($repositoryList | Where-Object {Test-NovaPackageRepositoryName -Repository $_ -Name $requestedRepository} | Select-Object -First 1)
    if ($resolvedRepository.Count -eq 1) {
        return $resolvedRepository[0]
    }

    Stop-NovaOperation -Message "Package repository not found: $Repository. Define it under Package.Repositories in project.json or provide -Url." -ErrorId 'Nova.Configuration.PackageRepositoryNotFound' -Category InvalidData -TargetObject $Repository
}
