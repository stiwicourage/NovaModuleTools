function Resolve-NovaPublishInvocation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [string]$Repository,
        [string]$ModuleDirectoryPath,
        [string]$ApiKey
    )

    if (-not [string]::IsNullOrWhiteSpace($Repository)) {
        return Resolve-NovaRepositoryPublishInvocation -ProjectInfo $ProjectInfo -Repository $Repository -ApiKey $ApiKey
    }

    return Resolve-NovaLocalPublishInvocation -ProjectInfo $ProjectInfo -ModuleDirectoryPath $ModuleDirectoryPath
}

function Resolve-NovaRepositoryPublishInvocation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][string]$Repository,
        [string]$ApiKey
    )

    return [pscustomobject]@{
        Action = (Get-Command -Name Publish-NovaBuiltModuleToRepository -CommandType Function).ScriptBlock
        Parameters = @{ProjectInfo = $ProjectInfo; Repository = $Repository; ApiKey = $ApiKey}
        Target = $Repository
        IsLocal = $false
    }
}

function Resolve-NovaLocalPublishInvocation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [string]$ModuleDirectoryPath
    )

    $resolvedModuleDirectoryPath = Resolve-NovaLocalPublishPath -ModuleDirectoryPath $ModuleDirectoryPath
    return [pscustomobject]@{
        Action = (Get-Command -Name Publish-NovaBuiltModuleToDirectory -CommandType Function).ScriptBlock
        Parameters = @{ProjectInfo = $ProjectInfo; ModuleDirectoryPath = $resolvedModuleDirectoryPath}
        Target = $resolvedModuleDirectoryPath
        IsLocal = $true
    }
}
