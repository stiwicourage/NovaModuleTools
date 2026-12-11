function Get-NovaEnabledPesterCodeCoverageSetting {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$ProjectPesterSettings
    )

    $codeCoverageSettings = Get-NovaPesterSettingValue -InputObject $ProjectPesterSettings -Name 'CodeCoverage'
    if ($true -eq [bool](Get-NovaPesterSettingValue -InputObject $codeCoverageSettings -Name 'Enabled')) {
        return $codeCoverageSettings
    }

    return $null
}
