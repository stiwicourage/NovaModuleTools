function Get-NovaCliForwardingParameterSet {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][hashtable]$BoundParameters, [switch]$IncludeShouldProcess)

    $parameters = @{}
    if ($BoundParameters.ContainsKey('Verbose')) {
        $parameters.Verbose = $true
    }

    if ($IncludeShouldProcess) {
        Add-NovaCliShouldProcessParameter -Parameters $parameters -BoundParameters $BoundParameters -WhatIfEnabled:$WhatIfPreference
    }

    return $parameters
}

function Add-NovaCliShouldProcessParameter {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Parameters, [Parameter(Mandatory)][hashtable]$BoundParameters, [switch]$WhatIfEnabled)

    if ($WhatIfEnabled) {
        $Parameters.WhatIf = $true
    }

    if ($BoundParameters.ContainsKey('Confirm')) {
        $Parameters.Confirm = [bool]$BoundParameters.Confirm
    }
}
