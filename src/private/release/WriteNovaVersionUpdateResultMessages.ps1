function Invoke-NovaVersionUpdateCiActivation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [Parameter(Mandatory)][hashtable]$Parameters,
        [switch]$ContinuousIntegration,
        [switch]$WhatIfEnabled
    )

    $ciActivatedCommand = Get-NovaVersionUpdateCiActivationCandidate -ProjectRoot $ProjectRoot -Enabled:($ContinuousIntegration -and -not $WhatIfEnabled)
    if ($null -eq $ciActivatedCommand) {
        return [pscustomobject]@{ShouldReturn = $false; Result = $null}
    }

    return [pscustomobject]@{ShouldReturn = $true; Result = & $ciActivatedCommand @Parameters}
}

function Get-NovaVersionUpdateCiActivationCandidate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$Enabled
    )

    if (-not $Enabled) {
        return $null
    }

    return Get-NovaVersionUpdateCiActivatedCommand -ProjectRoot $ProjectRoot
}

function Write-NovaVersionUpdateResultOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    $advisoryMessage = Get-NovaVersionUpdateResultAdvisoryMessage -Result $Result
    if (-not [string]::IsNullOrWhiteSpace($advisoryMessage)) {
        Write-Warning $advisoryMessage
    }

    Write-Message (Get-NovaVersionUpdateResultStatusMessage -Result $Result) -color (Get-NovaVersionUpdateResultStatusColor -Result $Result)

    foreach ($line in @(Get-NovaVersionUpdateResultDetailText -Result $Result) + @(Get-NovaVersionUpdateResultNextStepText -Result $Result)) {
        Write-Message $line
    }
}

function Get-NovaVersionUpdateResultAdvisoryMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    return Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'AdvisoryMessage'
}

function Get-NovaVersionUpdateResultStatusMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    if ([bool](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'Cancelled')) {
        return 'Version update cancelled before changing project.json.'
    }

    if ([bool](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'Previewed')) {
        return "Version update plan ready -> $( Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'NewVersion' )"
    }

    return "Updated project version to $( Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'NewVersion' )"
}

function Get-NovaVersionUpdateResultStatusColor {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    if ([bool](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'Cancelled')) {
        return 'Blue'
    }

    return 'Green'
}

function Get-NovaVersionUpdateResultDetailText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    return @(
        Get-NovaVersionUpdateResultTargetLine -Result $Result
        "Previous version: $( Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'PreviousVersion' )"
        "New version: $( Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'NewVersion' )"
        Get-NovaVersionUpdateResultLabelText -Result $Result
        Get-NovaVersionUpdateResultCommitCountLine -Result $Result
    ) | Where-Object {-not [string]::IsNullOrWhiteSpace($_)}
}

function Get-NovaVersionUpdateResultCommitCountLine {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    $commitCount = Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'CommitCount'
    if ($null -eq $commitCount) {
        return $null
    }

    return "Commits considered: $commitCount"
}

function Get-NovaVersionUpdateResultTargetLine {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    $versionFile = @('ProjectFile', 'Target') |
            ForEach-Object {Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name $_} |
            Where-Object {-not [string]::IsNullOrWhiteSpace($_)} |
            Select-Object -First 1
    if ($null -eq $versionFile) {
        return $null
    }

    return "Version file: $versionFile"
}

function Get-NovaVersionUpdateResultLabelText {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    $effectiveLabel = [string](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'EffectiveLabel')
    $detectedLabel = [string](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'Label')
    if ($effectiveLabel -eq $detectedLabel) {
        return @("Release label: $effectiveLabel")
    }

    return @("Detected release label: $detectedLabel", "Applied release label: $effectiveLabel")
}

function Get-NovaVersionUpdateResultNextStepText {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    return @('Next step:', (Get-NovaVersionUpdateResultNextStepCommand -Result $Result))
}

function Get-NovaVersionUpdateResultNextStepCommand {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Result
    )

    if ([bool](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'Cancelled')) {
        return 'Run Update-NovaModuleVersion again when you are ready to write the new version to project.json.'
    }

    if ([bool](Get-NovaVersionUpdateResultPropertyValue -Result $Result -Name 'Previewed')) {
        return 'Run Update-NovaModuleVersion without -WhatIf when you are ready to apply the version change.'
    }

    return 'Invoke-NovaBuild'
}

function Get-NovaVersionUpdateResultPropertyValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Result,
        [Parameter(Mandatory)][string]$Name
    )

    $property = $Result.PSObject.Properties[$Name]
    if ($null -eq $property) {
        return $null
    }

    return $property.Value
}
