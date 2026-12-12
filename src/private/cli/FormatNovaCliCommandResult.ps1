function Test-NovaCliNoUpdateResult {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [string]$Command,
        [object]$Result
    )

    if ($Command -ne 'update' -or $null -eq $Result) {
        return $false
    }

    $propertyNames = @($Result.PSObject.Properties.Name)
    return ($propertyNames -contains 'UpdateAvailable') -and ($propertyNames -contains 'CurrentVersion') -and -not $Result.UpdateAvailable
}

function Test-NovaCliVersionUpdateResult {
    [CmdletBinding()]
    [OutputType([bool])]
    param([string]$Command, [object]$Result)

    if ($Command -ne 'bump' -or $null -eq $Result) {
        return $false
    }

    $propertyNames = @($Result.PSObject.Properties.Name)
    $missingNames = @('PreviousVersion', 'NewVersion', 'Label', 'CommitCount', 'Applied') | Where-Object -FilterScript {$propertyNames -notcontains $_}
    return @($missingNames).Count -eq 0
}

function Format-NovaCliVersionUpdateResult {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    $summaryPrefix = $Result.Applied ? 'Version bump completed:' : 'Version plan:'

    return "$summaryPrefix $( $Result.PreviousVersion ) -> $( $Result.NewVersion ) | Label: $( $Result.Label ) | Commits: $( $Result.CommitCount )"
}

function Format-NovaCliNoUpdateResult {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][object]$Result)

    return @(
        "You're up to date!"
        "$( $Result.ModuleName ) $( $Result.CurrentVersion ) is currently the newest version available."
    )
}

function Format-NovaCliCommandResult {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([string]$Command, [object]$Result)

    if (Test-NovaCliNoUpdateResult -Command $Command -Result $Result) {
        return Format-NovaCliNoUpdateResult -Result $Result
    }

    if (Test-NovaCliVersionUpdateResult -Command $Command -Result $Result) {
        return Format-NovaCliVersionUpdateResult -Result $Result
    }

    return $Result
}
