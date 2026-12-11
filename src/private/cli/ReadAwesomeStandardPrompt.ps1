function Read-AwesomeStandardPrompt {
    param([Parameter(Mandatory)][object]$Ask, [Parameter(Mandatory)][object]$HostUi)

    $fieldDescription = Get-AwesomePromptFieldDescription -Ask $Ask
    $caption = Get-AwesomePromptValue -Ask $Ask -Name 'Caption'
    $message = Get-AwesomePromptValue -Ask $Ask -Name 'Message'

    do {
        $response = $HostUi.Prompt($caption, $message, @($fieldDescription))
        $retry = Test-AwesomePromptRequiresRetry -Ask $Ask -Response $response
        if ($retry) {
            Write-AwesomePromptRetryMessage -Ask $Ask -Response $response
        }
    } while ($retry)

    return Get-AwesomePromptResult -Ask $Ask -Response $response
}
