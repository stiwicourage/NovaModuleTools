function Invoke-NovaCliNotificationCommand {
    [CmdletBinding()]
    param(
        [AllowEmptyCollection()][string[]]$Arguments = @(),
        [Parameter(Mandatory)][hashtable]$CommonParameters,
        [Parameter(Mandatory)][hashtable]$MutatingCommonParameters
    )

    $notificationAction = ConvertFrom-NovaNotificationCliArgument -Arguments $Arguments
    if ($notificationAction -eq 'status') {
        return Get-NovaUpdateNotificationPreference @CommonParameters
    }

    $switchParameter = $notificationAction -eq 'enable' ? @{EnablePrereleaseNotifications = $true} : @{DisablePrereleaseNotifications = $true}
    return Set-NovaUpdateNotificationPreference @switchParameter @MutatingCommonParameters
}
