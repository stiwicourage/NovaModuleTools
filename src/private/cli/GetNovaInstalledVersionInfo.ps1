function Get-NovaInstalledVersionInfo {
    param($Module, [switch]$Installed, [switch]$InstalledNovaVersion)

    if ($Installed) { return Get-NovaInstalledProjectVersion }
    if ($InstalledNovaVersion) { return Format-NovaCliVersionString -Name $Module.Name -Version (Get-NovaCliInstalledVersion -Module $Module) }
}
