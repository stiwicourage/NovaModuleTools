function Get-NovaProjectInfo {
    [CmdletBinding(DefaultParameterSetName = 'ProjectInfo')]
    param([Parameter(Position = 0, ParameterSetName = 'ProjectInfo')][Parameter(Position = 0, ParameterSetName = 'ProjectVersion')][string]$Path = (Get-Location).Path, [Parameter(ParameterSetName = 'ProjectVersion')][switch]$Version, [Parameter(ParameterSetName = 'InstalledProjectVersion')][switch]$Installed, [Parameter(ParameterSetName = 'InstalledNovaVersion')][switch]$InstalledNovaVersion)

    if ($PSCmdlet.ParameterSetName -like 'Installed*') {
        return Get-NovaInstalledVersionInfo -Module $ExecutionContext.SessionState.Module -Installed:$Installed -InstalledNovaVersion:$InstalledNovaVersion
    }

    return Get-NovaProjectInfoResult -WorkflowContext (Get-NovaProjectInfoContext -Path $Path) -Version:$Version
}
