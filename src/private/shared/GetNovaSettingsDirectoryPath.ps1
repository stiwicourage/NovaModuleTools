function Get-NovaSettingsDirectoryPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ApplicationName
    )

    return Join-Path (Get-NovaSettingsRootPath) $ApplicationName
}

function Get-NovaConfiguredEnvironmentValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Name)

    $value = Get-NovaEnvironmentVariableValue -Name $Name
    return (Test-NovaConfiguredValue -Value $value) ? $value : $null
}

function Get-NovaSettingsRootPath {
    [CmdletBinding()]
    param([bool]$IsWindowsPlatform = $IsWindows)

    $appData = $IsWindowsPlatform ? (Get-NovaConfiguredEnvironmentValue -Name 'APPDATA') : $null
    $configHome = $appData ?? (Get-NovaConfiguredEnvironmentValue -Name 'XDG_CONFIG_HOME')
    return $configHome ?? (Join-Path $HOME '.config')
}
