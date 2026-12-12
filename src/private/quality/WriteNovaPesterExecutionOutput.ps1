function Write-NovaPesterExecutionOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution
    )

    $informationRecords = @(Get-NovaPesterExecutionInformationRecordBuffer -Execution $Execution)
    $nextInformationRecordIndex = [int](Get-NovaPropertyValue -InputObject $Execution -Name 'NextInformationRecordIndex')

    while ($nextInformationRecordIndex -lt $informationRecords.Count) {
        Write-NovaPesterExecutionRecord -Execution $Execution -Record $informationRecords[$nextInformationRecordIndex]
        $nextInformationRecordIndex += 1
    }

    $Execution.NextInformationRecordIndex = $nextInformationRecordIndex
}

function Write-NovaPesterExecutionRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][object]$Record
    )

    Invoke-NovaPesterExecutionProgressStateUpdate -Execution $Execution -Record $Record
    Write-NovaPesterInformationRecord -Record $Record
}

function Invoke-NovaPesterExecutionProgressStateUpdate {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution,
        [Parameter(Mandatory)][object]$Record
    )

    $messageText = Get-NovaPesterInformationMessageText -Record $Record
    $discoveredTestCount = Get-NovaPesterDiscoveredTestCount -MessageText $messageText
    if ($null -ne $discoveredTestCount) {
        $Execution.TotalTestCount = $discoveredTestCount
    } elseif (Test-NovaPesterTestCompletionMessage -Record $Record -MessageText $messageText) {
        $Execution.CompletedTestCount = (Get-NovaPropertyValue -InputObject $Execution -Name 'CompletedTestCount') + 1
    }
}

function Test-NovaPesterTestCompletionMessage {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][object]$Record,
        [AllowNull()][string]$MessageText
    )

    $messageData = Get-NovaPropertyValue -InputObject $Record -Name 'MessageData'
    $isNoNewLineHostMessage = (Test-NovaPesterHostInformationMessage -MessageData $messageData) -and ($true -eq [bool](Get-NovaPropertyValue -InputObject $messageData -Name 'NoNewLine'))
    if (-not $isNoNewLineHostMessage) {
        return $false
    }

    return [string]$MessageText -match '^\s+\[(\+|-|!|\?)\]\s+'
}

function Write-NovaPesterHostInformationMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$MessageData
    )

    $writeHostParameters = Get-NovaPesterHostMessageParameterMap -MessageData $MessageData
    Write-Host @writeHostParameters
}

function Get-NovaPesterHostMessageParameterMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][object]$MessageData
    )

    $writeHostParameters = @{Object = $MessageData.Message}
    if ($true -eq [bool](Get-NovaPropertyValue -InputObject $MessageData -Name 'NoNewLine')) {
        $writeHostParameters.NoNewline = $true
    }

    Add-NovaPesterHostColorParameter -Parameters $writeHostParameters -MessageData $MessageData
    return $writeHostParameters
}

function Add-NovaPesterHostColorParameter {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Parameters,
        [Parameter(Mandatory)][object]$MessageData
    )

    foreach ($colorName in 'ForegroundColor', 'BackgroundColor') {
        $colorValue = Get-NovaPropertyValue -InputObject $MessageData -Name $colorName
        if ($null -ne $colorValue) {
            $Parameters[$colorName] = $colorValue
        }
    }
}

function Get-NovaPesterExecutionInformationRecordBuffer {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Execution
    )

    $powershell = Get-NovaPropertyValue -InputObject $Execution -Name 'PowerShell'
    if ($null -eq $powershell) {
        return @()
    }

    return @(Get-NovaPropertyValue -InputObject $powershell.Streams -Name 'Information')
}

function Write-NovaPesterInformationRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Record
    )

    $messageData = Get-NovaPropertyValue -InputObject $Record -Name 'MessageData'
    $tags = @(Get-NovaPropertyValue -InputObject $Record -Name 'Tags')
    if (($tags -contains 'PSHOST') -and (Test-NovaPesterHostInformationMessage -MessageData $messageData)) {
        Write-NovaPesterHostInformationMessage -MessageData $messageData
        return
    }

    Write-Information -MessageData $messageData -Tags $tags -InformationAction Continue
}

function Get-NovaPesterInformationMessageText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$Record
    )

    $messageData = Get-NovaPropertyValue -InputObject $Record -Name 'MessageData'
    if (Test-NovaPesterHostInformationMessage -MessageData $messageData) {
        return [string](Get-NovaPropertyValue -InputObject $messageData -Name 'Message')
    }

    return [string]$messageData
}

function Get-NovaPesterDiscoveredTestCount {
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [AllowNull()][string]$MessageText
    )

    $match = [System.Text.RegularExpressions.Regex]::Match([string]$MessageText, 'Discovery found (?<Count>\d+) tests? in')
    if (-not $match.Success) {
        return $null
    }

    return [int]$match.Groups['Count'].Value
}

function Test-NovaPesterHostInformationMessage {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [AllowNull()][object]$MessageData
    )

    return $null -ne $MessageData -and $MessageData.PSObject.Properties.Name -contains 'Message'
}
