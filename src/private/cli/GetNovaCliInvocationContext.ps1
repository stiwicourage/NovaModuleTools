function Get-NovaCliResolvedInvocationContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Command, [AllowEmptyCollection()][string[]]$Arguments = @(), [Parameter(Mandatory)][string]$ModuleName,
        [Parameter(Mandatory)][hashtable]$CommonParameters, [Parameter(Mandatory)][hashtable]$MutatingCommonParameters,
        [Parameter(Mandatory)][bool]$WhatIfEnabled, [Parameter(Mandatory)][bool]$CliConfirmEnabled, [AllowNull()][pscustomobject]$HelpRequest = $null
    )

    return [pscustomobject]@{
        Command = $Command; Arguments = @($Arguments); ModuleName = $ModuleName
        CommonParameters = $CommonParameters; MutatingCommonParameters = $MutatingCommonParameters
        IsHelpRequest = $null -ne $HelpRequest; HelpRequest = $HelpRequest
        WhatIfEnabled = $WhatIfEnabled; CliConfirmEnabled = $CliConfirmEnabled
    }
}

function Get-NovaCliInvocationWhatIfState {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [switch]$WhatIfEnabled,
        [Parameter(Mandatory)][hashtable]$MutatingCommonParameters,
        [switch]$RoutingWhatIfEnabled
    )

    return $WhatIfEnabled.IsPresent -or $RoutingWhatIfEnabled.IsPresent -or $MutatingCommonParameters.ContainsKey('WhatIf')
}

function Get-NovaCliInvocationConfirmState {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][hashtable]$MutatingCommonParameters
    )

    if (-not $MutatingCommonParameters.ContainsKey('Confirm')) {
        return $false
    }

    $cliConfirmEnabled = [bool]$MutatingCommonParameters.Confirm
    $MutatingCommonParameters.Remove('Confirm')
    return $cliConfirmEnabled
}

function Get-NovaCliHelpInvocationContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$HelpRequest,
        [Parameter(Mandatory)][hashtable]$CommonParameters,
        [Parameter(Mandatory)][hashtable]$MutatingCommonParameters,
        [Parameter(Mandatory)][bool]$WhatIfState
    )

    $moduleName = $ExecutionContext.SessionState.Module.Name
    return Get-NovaCliResolvedInvocationContext -Command $HelpRequest.Command -Arguments @() -CommonParameters $CommonParameters -MutatingCommonParameters $MutatingCommonParameters -ModuleName $moduleName -WhatIfEnabled:$WhatIfState -CliConfirmEnabled:$false -HelpRequest $HelpRequest
}

function Add-NovaCliForwardedVerbose {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$CommonParameters, [Parameter(Mandatory)][hashtable]$ForwardedParameters)

    if ($ForwardedParameters.ContainsKey('Verbose')) {
        $CommonParameters.Verbose = $true
    }
}

function Get-NovaCliRoutedInvocationContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$RoutingState,
        [Parameter(Mandatory)][hashtable]$CommonParameters,
        [Parameter(Mandatory)][hashtable]$MutatingCommonParameters,
        [switch]$WhatIfEnabled
    )

    $cliConfirmEnabled = Get-NovaCliInvocationConfirmState -MutatingCommonParameters $MutatingCommonParameters
    Add-NovaCliForwardedVerbose -CommonParameters $CommonParameters -ForwardedParameters $RoutingState.ForwardedParameters
    $merged = Merge-NovaCliParameterSet -BaseParameters $MutatingCommonParameters -AdditionalParameters $RoutingState.ForwardedParameters
    $whatIfState = Get-NovaCliInvocationWhatIfState -WhatIfEnabled:$WhatIfEnabled -MutatingCommonParameters $merged -RoutingWhatIfEnabled:$RoutingState.WhatIfEnabled
    $moduleName = $ExecutionContext.SessionState.Module.Name

    return Get-NovaCliResolvedInvocationContext -Command $RoutingState.Command -Arguments $RoutingState.Arguments -CommonParameters $CommonParameters -MutatingCommonParameters $merged -ModuleName $moduleName -WhatIfEnabled:$whatIfState -CliConfirmEnabled:($cliConfirmEnabled -or $RoutingState.CliConfirmEnabled)
}

function Get-NovaCliInvocationContext {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationRequest, [switch]$WhatIfEnabled)

    $commonParameters = Get-NovaCliForwardingParameterSet -BoundParameters $InvocationRequest.BoundParameters
    $mutatingCommonParameters = Get-NovaCliForwardingParameterSet -BoundParameters $InvocationRequest.BoundParameters -IncludeShouldProcess
    $normalizedArguments = ConvertTo-NovaCliArgumentArray -BoundParameters $InvocationRequest.BoundParameters -Arguments $InvocationRequest.Arguments

    Assert-NovaCliArgumentSyntax -Arguments (@($InvocationRequest.Command) + $normalizedArguments)
    $helpRequest = Get-NovaCliHelpRequest -Command $InvocationRequest.Command -Arguments $normalizedArguments
    if ($null -ne $helpRequest) {
        $whatIfState = Get-NovaCliInvocationWhatIfState -WhatIfEnabled:$WhatIfEnabled -MutatingCommonParameters $mutatingCommonParameters
        return Get-NovaCliHelpInvocationContext -HelpRequest $helpRequest -CommonParameters $commonParameters -MutatingCommonParameters $mutatingCommonParameters -WhatIfState $whatIfState
    }

    $routingState = Get-NovaCliArgumentRoutingState -Command $InvocationRequest.Command -Arguments $normalizedArguments
    return Get-NovaCliRoutedInvocationContext -RoutingState $routingState -CommonParameters $commonParameters -MutatingCommonParameters $mutatingCommonParameters -WhatIfEnabled:$WhatIfEnabled
}
