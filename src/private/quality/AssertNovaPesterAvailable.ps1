function Assert-NovaPesterAvailable {
    [CmdletBinding()]
    param(
        [AllowNull()][pscustomobject]$ProjectInfo
    )

    $moduleSpecification = Get-NovaSupportedPesterModuleSpecification -ProjectInfo $ProjectInfo
    Import-NovaSupportedPesterModule -ModuleSpecification $moduleSpecification
    return $moduleSpecification
}

function Import-NovaSupportedPesterModule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ModuleSpecification
    )

    Import-Module -FullyQualifiedName $ModuleSpecification.FullyQualifiedName -Force -ErrorAction Stop | Out-Null
}
