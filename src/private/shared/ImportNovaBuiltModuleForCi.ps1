function Resolve-NovaCiProjectInfo {
    [CmdletBinding()]
    param(
        [string]$ProjectRoot = (Get-Location).Path,
        [pscustomobject]$ProjectInfo
    )

    if ($null -ne $ProjectInfo) {
        return $ProjectInfo
    }

    return Get-NovaProjectInfo -Path $ProjectRoot
}

function Get-NovaBuiltModuleManifestPathForCi {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    return Join-Path $ProjectInfo.OutputModuleDir "$( $ProjectInfo.ProjectName ).psd1"
}

function Get-NovaBuiltModuleCiRestoreAction
{
    [CmdletBinding()]
    [OutputType([scriptblock])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    $moduleManifestPath = Get-NovaBuiltModuleManifestPathForCi -ProjectInfo $ProjectInfo
    if (-not (Test-Path -LiteralPath $moduleManifestPath))
    {
        throw "Built module manifest not found: $moduleManifestPath"
    }

    return Get-NovaBuiltModuleCiRestoreScript -ModuleName $ProjectInfo.ProjectName -ManifestPath $moduleManifestPath
}

function Get-NovaBuiltModuleCiRestoreScript
{
    [CmdletBinding()]
    [OutputType([scriptblock])]
    param(
        [Parameter(Mandatory)][string]$ModuleName,
        [Parameter(Mandatory)][string]$ManifestPath
    )

    $quotedName = $ModuleName.Replace("'", "''")
    $quotedPath = $ManifestPath.Replace("'", "''")
    # Only built-in commands: the action must keep working after it removes the module that created it.
    return [scriptblock]::Create("Get-Module -Name '$quotedName' -All | Remove-Module -Force -ErrorAction SilentlyContinue; Import-Module -Name '$quotedPath' -Force -Global -PassThru -ErrorAction Stop")
}

function Import-NovaBuiltModuleForCi {
    [CmdletBinding()]
    param(
        [string]$ProjectRoot = (Get-Location).Path,
        [pscustomobject]$ProjectInfo
    )

    $resolvedProjectInfo = Resolve-NovaCiProjectInfo -ProjectRoot $ProjectRoot -ProjectInfo $ProjectInfo
    return & (Get-NovaBuiltModuleCiRestoreAction -ProjectInfo $resolvedProjectInfo)
}
