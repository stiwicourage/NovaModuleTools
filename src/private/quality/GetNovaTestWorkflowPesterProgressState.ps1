function Get-NovaTestWorkflowPesterProgressState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][pscustomobject]$ProgressContext
    )

    $totalTestCount = Get-NovaPropertyValue -InputObject $Execution -Name 'TotalTestCount'
    $startPercentComplete = Get-NovaPropertyValue -InputObject $ProgressContext -Name 'StartPercentComplete'
    $endPercentComplete = Get-NovaPropertyValue -InputObject $ProgressContext -Name 'EndPercentComplete'
    $completedTestCount = Get-NovaPropertyValue -InputObject $Execution -Name 'CompletedTestCount'

    return [pscustomobject]@{
        Status = Get-NovaTestWorkflowPesterStatus -TotalTestCount $totalTestCount
        PercentComplete = Get-NovaTestWorkflowPesterPercentComplete -StartPercentComplete $startPercentComplete -EndPercentComplete $endPercentComplete -CompletedTestCount $completedTestCount -TotalTestCount $totalTestCount
    }
}

function Get-NovaTestWorkflowPesterPercentComplete {
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)][int]$StartPercentComplete,
        [Parameter(Mandatory)][int]$EndPercentComplete,
        [Parameter(Mandatory)][int]$CompletedTestCount,
        [AllowNull()][object]$TotalTestCount
    )

    if ($null -eq $TotalTestCount) { return $StartPercentComplete }
    if ($TotalTestCount -le 0) { return $EndPercentComplete }

    $percentComplete = $StartPercentComplete + [int][math]::Floor(($CompletedTestCount / $TotalTestCount) * ($EndPercentComplete - $StartPercentComplete))
    return Limit-NovaPercentRange -Value $percentComplete -Start $StartPercentComplete -End $EndPercentComplete
}

function Limit-NovaPercentRange {
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)][int]$Value,
        [Parameter(Mandatory)][int]$Start,
        [Parameter(Mandatory)][int]$End
    )

    return $(if ($Value -gt $End) { $End } elseif ($Value -lt $Start) { $Start } else { $Value })
}

function Get-NovaTestWorkflowPesterStatus {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()][object]$TotalTestCount
    )

    if ($null -eq $TotalTestCount) {
        return 'Discovering Pester tests'
    }

    return 'Running Pester tests'
}
