function Get-NovaUpdateNotificationPreferenceChangeContextObject {
    [CmdletBinding()]
    param([Parameter(Mandatory)][bool]$Enabled, [Parameter(Mandatory)][hashtable]$WorkflowParams)

    return [pscustomobject]@{
        PrereleaseNotificationsEnabled = $Enabled
        Target = Get-NovaUpdateSettingsFilePath
        Action = ($Enabled ? 'Enable' : 'Disable') + ' prerelease self-update notifications'
        WorkflowParams = $WorkflowParams
    }
}

function Get-NovaUpdateNotificationPreferenceChangeContext {
    [CmdletBinding()]
    param([switch]$EnablePrereleaseNotifications, [switch]$DisablePrereleaseNotifications, [hashtable]$WorkflowParams = @{})

    if ($EnablePrereleaseNotifications.IsPresent) {
        return Get-NovaUpdateNotificationPreferenceChangeContextObject -Enabled $true -WorkflowParams $WorkflowParams
    }

    if ($DisablePrereleaseNotifications.IsPresent) {
        return Get-NovaUpdateNotificationPreferenceChangeContextObject -Enabled $false -WorkflowParams $WorkflowParams
    }

    Stop-NovaOperation -Message 'Specify either -EnablePrereleaseNotifications or -DisablePrereleaseNotifications. Example: Set-NovaUpdateNotificationPreference -DisablePrereleaseNotifications' -ErrorId 'Nova.Validation.UpdateNotificationPreferenceChangeRequired' -Category InvalidArgument -TargetObject 'PrereleaseNotifications'
}
