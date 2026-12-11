function Get-NovaTestWorkflowPesterConfiguration {
    [CmdletBinding()]
    param(
        [AllowNull()][object]$ProjectPesterSettings,
        [Parameter(Mandatory)][bool]$CoverageEnabled
    )

    if ($CoverageEnabled) {
        return $ProjectPesterSettings
    }

    return [pscustomobject]@{
        CodeCoverage = [pscustomobject]@{
            Enabled = $false
        }
    }
}
