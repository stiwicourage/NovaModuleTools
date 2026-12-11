function Get-NovaReleaseRequestedPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$BoundParameters
    )

    if ( $BoundParameters.ContainsKey('Path')) {
        return $BoundParameters.Path
    }

    return (Get-Location).Path
}

function Get-NovaReleaseBoundValueOrDefault {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$BoundParameters,
        [Parameter(Mandatory)][string]$Name,
        $DefaultValue = $null
    )

    if ( $BoundParameters.ContainsKey($Name)) {
        return $BoundParameters[$Name]
    }

    return $DefaultValue
}

function Test-NovaReleaseBoundSwitch {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][hashtable]$BoundParameters,
        [Parameter(Mandatory)][string]$Name
    )

    return $BoundParameters.ContainsKey($Name) -and [bool]$BoundParameters[$Name]
}

function Get-NovaReleaseRequest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$BoundParameters,
        [Parameter(Mandatory)][string]$ParameterSetName
    )

    $request = [ordered]@{ParameterSetName = $ParameterSetName} + (Get-NovaReleaseRequestValueMap -BoundParameters $BoundParameters) + (Get-NovaReleaseRequestSwitchMap -BoundParameters $BoundParameters)
    return [pscustomobject]$request
}

function Get-NovaReleaseRequestValueMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][hashtable]$BoundParameters
    )

    return [ordered]@{
        PublishOption = Get-NovaReleaseBoundValueOrDefault -BoundParameters $BoundParameters -Name 'PublishOption' -DefaultValue @{}
        Repository = Get-NovaReleaseBoundValueOrDefault -BoundParameters $BoundParameters -Name 'Repository'
        ModuleDirectoryPath = Get-NovaReleaseBoundValueOrDefault -BoundParameters $BoundParameters -Name 'ModuleDirectoryPath'
        ApiKey = Get-NovaReleaseBoundValueOrDefault -BoundParameters $BoundParameters -Name 'ApiKey'
    }
}

function Get-NovaReleaseRequestSwitchMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][hashtable]$BoundParameters
    )

    return [ordered]@{
        LocalRequested = Test-NovaReleaseBoundSwitch -BoundParameters $BoundParameters -Name 'Local'
        SkipTestsRequested = Test-NovaReleaseBoundSwitch -BoundParameters $BoundParameters -Name 'SkipTests'
        ContinuousIntegrationRequested = Test-NovaReleaseBoundSwitch -BoundParameters $BoundParameters -Name 'ContinuousIntegration'
        OverrideWarningRequested = Test-NovaReleaseBoundSwitch -BoundParameters $BoundParameters -Name 'OverrideWarning'
    }
}
