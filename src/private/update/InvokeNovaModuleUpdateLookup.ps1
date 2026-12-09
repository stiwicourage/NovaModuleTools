function Invoke-NovaModuleUpdateLookup {
    [CmdletBinding()]
    param(
        [string]$ModuleName = 'NovaModuleTools',
        [bool]$AllowPrereleaseNotifications,
        [int]$TimeoutMilliseconds = 6000,
        [string]$LookupScript
    )

    if ( [string]::IsNullOrWhiteSpace($LookupScript)) {
        $LookupScript = Get-NovaModuleUpdateLookupScript
    }

    return Invoke-NovaPowerShellScriptWithTimeout -Script $LookupScript -ArgumentList @($ModuleName, $AllowPrereleaseNotifications) -TimeoutMilliseconds $TimeoutMilliseconds
}
