function Copy-NovaPublishOption {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [hashtable]$PublishOption = @{}
    )

    $copiedPublishOption = @{}
    foreach ($optionName in $PublishOption.Keys) {
        $copiedPublishOption[$optionName] = $PublishOption[$optionName]
    }

    return $copiedPublishOption
}

function Get-NovaReleasePublishOption {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ReleaseParameters
    )

    $releasePublishOption = Get-NovaReleaseBasePublishOption -ReleaseParameters $ReleaseParameters
    $releasePublishOption.SkipTests = $ReleaseParameters.SkipTestsRequested
    $releasePublishOption.ContinuousIntegration = $ReleaseParameters.ContinuousIntegrationRequested
    $releasePublishOption.OverrideWarning = $ReleaseParameters.OverrideWarningRequested
    return $releasePublishOption
}

function Get-NovaReleaseBasePublishOption {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][pscustomobject]$ReleaseParameters)

    # TODO: Remove the PublishOption parameter-set branch after 2026-07-01.
    if ($ReleaseParameters.ParameterSetName -eq 'PublishOption') {
        return Copy-NovaPublishOption -PublishOption $ReleaseParameters.PublishOption
    }

    return @{
        Local = $ReleaseParameters.LocalRequested
        Repository = $ReleaseParameters.Repository
        ModuleDirectoryPath = $ReleaseParameters.ModuleDirectoryPath
        ApiKey = $ReleaseParameters.ApiKey
    }
}
