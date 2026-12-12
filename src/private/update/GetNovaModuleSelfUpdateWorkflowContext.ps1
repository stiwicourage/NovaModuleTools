function Get-NovaModuleSelfUpdateWorkflowContext {
    [CmdletBinding()] param([pscustomobject]$Preference, [pscustomobject]$InstalledModule, [object]$UpdatePlan, [hashtable]$WorkflowParams = @{})

    $resolvedPreference = $Preference ?? (Read-NovaUpdateNotificationPreference)
    $resolvedInstalledModule = $InstalledModule ?? (Get-NovaInstalledModuleVersionInfo)
    $resolvedUpdatePlan = $UpdatePlan ?? (Get-NovaPSModuleUpdatePlan -Module $resolvedInstalledModule.Module -PrereleaseNotificationsEnabled $resolvedPreference.PrereleaseNotificationsEnabled)
    $plan = Get-NovaModuleSelfUpdatePlan -InstalledModule $resolvedInstalledModule -UpdatePlan $resolvedUpdatePlan -PrereleaseNotificationsEnabled $resolvedPreference.PrereleaseNotificationsEnabled

    return [pscustomobject]@{
        Preference = $resolvedPreference
        InstalledModule = $resolvedInstalledModule
        UpdatePlan = $resolvedUpdatePlan
        WorkflowParams = $WorkflowParams
        Plan = $plan
        Action = "Update NovaModuleTools to $($plan.IsPrereleaseTarget ? 'prerelease version' : 'version') $( $plan.TargetVersion )"
    }
}
