function Publish-NovaBuiltModule {
    [CmdletBinding(DefaultParameterSetName = 'Local')]
    param(
        [Parameter(ParameterSetName = 'Repository')][string]$Repository,
        [string]$ModuleDirectoryPath,
        [string]$ApiKey,
        [pscustomobject]$ProjectInfo = (Get-NovaProjectInfo)
    )

    Assert-NovaBuiltModuleOutputPresent -ProjectInfo $ProjectInfo
    if ($PSBoundParameters.ContainsKey('Repository')) {
        return Publish-NovaBuiltModuleToRepository -ProjectInfo $ProjectInfo -Repository $Repository -ApiKey $ApiKey
    }

    Publish-NovaBuiltModuleToDirectory -ProjectInfo $ProjectInfo -ModuleDirectoryPath (Get-NovaBuiltModuleLocalPublishPath -ModuleDirectoryPath $ModuleDirectoryPath)
}

function Assert-NovaBuiltModuleOutputPresent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    if (-not (Test-Path -LiteralPath $ProjectInfo.OutputModuleDir)) {
        Stop-NovaOperation -Message 'Dist folder is empty, build the module before running publish command' -ErrorId 'Nova.Environment.ReleaseBuildOutputNotFound' -Category ObjectNotFound -TargetObject $ProjectInfo.OutputModuleDir
    }
}

function Get-NovaBuiltModuleLocalPublishPath {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [string]$ModuleDirectoryPath
    )

    if ( [string]::IsNullOrWhiteSpace($ModuleDirectoryPath)) {
        return Resolve-NovaLocalPublishPath -ModuleDirectoryPath $ModuleDirectoryPath
    }

    return $ModuleDirectoryPath
}
