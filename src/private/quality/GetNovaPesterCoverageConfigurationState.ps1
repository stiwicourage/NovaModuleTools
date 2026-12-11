function Get-NovaPesterCoverageConfigurationState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][bool]$CoverageEnabled
    )

    $codeCoverageSettings = Get-NovaEnabledPesterCodeCoverageSetting -ProjectPesterSettings $ProjectInfo.Pester
    if (-not $CoverageEnabled -or $null -eq $codeCoverageSettings) {
        return Get-NovaDisabledPesterCoverageConfiguration
    }

    return New-NovaPesterCoverageConfiguration -ProjectInfo $ProjectInfo
}

function New-NovaPesterCoverageConfiguration {
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Builds an in-memory object only.')]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    return [pscustomobject]@{
        Enabled = $true
        CoveragePercentTarget = Get-NovaConfiguredPesterCoveragePercentTarget -ProjectPesterSettings $ProjectInfo.Pester
        Path = @(Get-NovaResolvedPesterCoveragePath -ProjectInfo $ProjectInfo)
    }
}

function Get-NovaDisabledPesterCoverageConfiguration {
    [CmdletBinding()]
    param()

    return [pscustomobject]@{
        Enabled = $false
        CoveragePercentTarget = $null
        Path = @()
    }
}

function Get-NovaConfiguredPesterCoveragePercentTarget {
    [CmdletBinding()]
    [OutputType([double])]
    param(
        [Parameter(Mandatory)][object]$ProjectPesterSettings
    )

    $codeCoverageSettings = Get-NovaEnabledPesterCodeCoverageSetting -ProjectPesterSettings $ProjectPesterSettings
    $coveragePercentTarget = Get-NovaPesterSettingValue -InputObject $codeCoverageSettings -Name 'CoveragePercentTarget'
    if ([string]::IsNullOrWhiteSpace([string]$coveragePercentTarget)) {
        return $null
    }

    return [double]$coveragePercentTarget
}
