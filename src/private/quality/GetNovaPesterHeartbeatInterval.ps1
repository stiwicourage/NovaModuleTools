function Get-NovaPesterHeartbeatInterval {
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProgressContext
    )

    $heartbeatMilliseconds = Get-NovaPropertyValue -InputObject $ProgressContext -Name 'HeartbeatMilliseconds'
    if ($null -eq $heartbeatMilliseconds) {
        return 2000
    }

    return $heartbeatMilliseconds
}
