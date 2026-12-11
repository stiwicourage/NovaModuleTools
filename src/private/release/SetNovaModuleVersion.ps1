function Get-NovaModuleVersionWriteResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Change,
        [switch]$Applied
    )

    return [pscustomobject]@{
        ProjectFile = $Change.ProjectFile
        Target = [System.IO.Path]::GetFileName($Change.ProjectFile)
        PreviousVersion = $Change.PreviousVersion
        NewVersion = $Change.NewVersion
        Applied = [bool]$Applied
    }
}

function Get-NovaModuleVersionChange {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Plan
    )
    Write-Verbose 'Running Version Update'
    $jsonContent = Read-ProjectJsonData -ProjectJsonPath $Plan.ProjectFile

    return [pscustomobject]@{
        ProjectFile = $Plan.ProjectFile
        JsonContent = $jsonContent
        PreviousVersion = [string]$jsonContent.Version
        NewVersion = $Plan.NewVersion.ToString()
    }
}

function Save-NovaModuleVersionChange {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Change
    )

    $Change.JsonContent.Version = $Change.NewVersion
    Write-ProjectJsonData -ProjectJsonPath $Change.ProjectFile -Data $Change.JsonContent
}

function Set-NovaModuleVersion {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [ValidateSet('Major', 'Minor', 'Patch')][string]$Label = 'Patch',
        [switch]$PreviewRelease,
        [switch]$StableRelease,
        [pscustomobject]$ProjectInfo
    )
    $change = Get-NovaModuleVersionChange -Plan (Get-NovaVersionUpdatePlan -ProjectInfo $ProjectInfo -Label $Label -PreviewRelease:$PreviewRelease -StableRelease:$StableRelease)
    $applied = $PSCmdlet.ShouldProcess([System.IO.Path]::GetFileName($change.ProjectFile), "Set module version to $( $change.NewVersion )")
    if ($applied) {
        Save-NovaModuleVersionChange -Change $change
    }

    return Get-NovaModuleVersionWriteResult -Change $change -Applied:$applied
}
