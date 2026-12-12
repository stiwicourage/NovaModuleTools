function Get-NovaConfiguredCoveragePercentTarget {
    [CmdletBinding()]
    [OutputType([double])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $settings = Get-NovaCodeCoverageConfiguration -WorkflowContext $WorkflowContext
    $target = Get-NovaPropertyValue -InputObject $settings -Name 'CoveragePercentTarget'
    $isDisabled = $true -ne [bool](Get-NovaPropertyValue -InputObject $settings -Name 'Enabled')
    if ($isDisabled -or [string]::IsNullOrWhiteSpace([string]$target)) { return $null }

    return [double]$target
}

function Get-NovaCodeCoverageConfiguration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $pesterSettings = Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'PesterSettings'
    if ($null -eq $pesterSettings) {
        $projectInfo = Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'ProjectInfo'
        $pesterSettings = Get-NovaPropertyValue -InputObject $projectInfo -Name 'Pester'
    }

    return Get-NovaPropertyValue -InputObject $pesterSettings -Name 'CodeCoverage'
}
