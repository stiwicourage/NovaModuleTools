function Confirm-NovaModuleSelfUpdateTarget {
    [OutputType([bool])]
    param($Cmdlet, $Plan, [switch]$WhatIfEnabled)

    if (-not $Plan.IsPrereleaseTarget -or $WhatIfEnabled) { return $true }

    return [bool](Confirm-NovaPrereleaseModuleUpdate -Cmdlet $Cmdlet -CurrentVersion $Plan.CurrentVersion -TargetVersion $Plan.TargetVersion)
}
