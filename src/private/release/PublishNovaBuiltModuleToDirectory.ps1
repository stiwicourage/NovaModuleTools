function Publish-NovaBuiltModuleToDirectory {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][string]$ModuleDirectoryPath
    )

    if (-not $PSCmdlet.ShouldProcess($ModuleDirectoryPath, 'Copy built module to local module path')) {
        return
    }

    $versionDirectory = Get-NovaLocalPublishVersionDirectory -ProjectInfo $ProjectInfo -ModuleDirectoryPath $ModuleDirectoryPath
    Copy-NovaBuiltModuleToVersionDirectory -ProjectInfo $ProjectInfo -VersionDirectory $versionDirectory
}

function Copy-NovaBuiltModuleToVersionDirectory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][string]$VersionDirectory
    )

    if (Test-Path -LiteralPath $VersionDirectory) {
        Remove-Item -LiteralPath $VersionDirectory -Recurse -Force -ErrorAction Stop
    }

    New-Item -Path (Split-Path -Parent $VersionDirectory) -ItemType Directory -Force | Out-Null
    Copy-Item -LiteralPath $ProjectInfo.OutputModuleDir -Destination $VersionDirectory -Recurse -ErrorAction Stop
}
