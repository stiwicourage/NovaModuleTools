function Get-NovaReleaseCommandRequest {
    param([System.Collections.IDictionary]$BoundParameters, [string]$ParameterSetName)

    # TODO: Remove legacy PublishOption compatibility after 2026-07-01.
    $publishOption = Get-NovaReleasePublishOption -ReleaseParameters (Get-NovaReleaseRequest -BoundParameters $BoundParameters -ParameterSetName $ParameterSetName)
    return [pscustomobject]@{Path = Get-NovaReleaseRequestedPath -BoundParameters $BoundParameters; PublishOption = $publishOption}
}
