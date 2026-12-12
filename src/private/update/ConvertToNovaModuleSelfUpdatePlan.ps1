function Get-NovaModuleSelfUpdatePlanState {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][object]$UpdatePlan)

    $updateAvailable = $UpdatePlan.Disposition -ceq 'UpdateAvailable'
    $prereleaseTarget = $updateAvailable -and [bool]$UpdatePlan.TargetIsPrerelease
    return @{
        TargetVersion = $updateAvailable ? [string]$UpdatePlan.TargetVersion : $null
        LookupCandidateChannel = $UpdatePlan.TargetIsPrerelease ? 'Prerelease' : 'Stable'
        UpdateAvailable = $updateAvailable
        RestartRequired = $UpdatePlan.Disposition -ceq 'AlreadyInstalledRestartRequired'
        IsPrereleaseTarget = $prereleaseTarget
        UsedAllowPrerelease = $prereleaseTarget
    }
}

function ConvertTo-NovaModuleSelfUpdatePlan {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InstalledModule, [Parameter(Mandatory)][object]$UpdatePlan, [Parameter(Mandatory)][bool]$PrereleaseNotificationsEnabled)

    return [pscustomobject]((Get-NovaModuleSelfUpdatePlanState -UpdatePlan $UpdatePlan) + @{
        ModuleName = $InstalledModule.ModuleName
        CurrentVersion = $InstalledModule.Version
        LookupCandidateVersion = [string]$UpdatePlan.TargetVersion
        LookupRepository = $UpdatePlan.RepositoryName
        Scope = $UpdatePlan.Scope
        PrereleaseNotificationsEnabled = $PrereleaseNotificationsEnabled
        Updated = $false
        Cancelled = $false
    })
}
