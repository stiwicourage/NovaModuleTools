function Invoke-NovaModuleUpdateNotificationSafely {
    [CmdletBinding()]
    param(
        [int]$TimeoutMilliseconds = 6000
    )

    try {
        Invoke-NovaModuleUpdateNotification -TimeoutMilliseconds $TimeoutMilliseconds
    } catch {
        $null = $_
    }
}

