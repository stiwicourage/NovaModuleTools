function Read-AwesomeHost {
    [CmdletBinding()]
    param (
        [Parameter()]
        [object]
        $Ask
    )

    $hostUi = Get-AwesomeHostUi
    if (-not (Test-AwesomeAskHasChoice -Ask $Ask)) {
        return Read-AwesomeStandardPrompt -Ask $Ask -HostUi $hostUi
    }

    return Read-AwesomeChoicePrompt -Ask $Ask -HostUi $hostUi
}

function Test-AwesomeAskHasChoice {
    [CmdletBinding()]
    [OutputType([bool])]
    param([object]$Ask)

    if ($Ask -is [System.Collections.IDictionary]) {
        return $Ask.Contains('Choice') -and $null -ne $Ask['Choice']
    }

    $choiceProperty = $Ask.PSObject.Properties['Choice']
    return $null -ne $choiceProperty -and $null -ne $choiceProperty.Value
}
