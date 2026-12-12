function Test-NovaModuleQuestionShouldBeAsked {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][object]$Question,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Answer
    )

    $condition = Get-AwesomePromptValue -Ask $Question -Name 'Condition'
    if ($null -eq $condition) {
        return $true
    }

    return [bool](& $condition $Answer)
}

function Add-NovaModuleQuestionAnswer {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$Answer, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][object]$Question)

    if (-not (Test-NovaModuleQuestionShouldBeAsked -Question $Question -Answer $Answer)) {
        return
    }

    $Answer[$Key] = Read-AwesomeHost -Ask $Question
    Assert-NovaModuleQuestionAnswerValid -Question $Question -Value $Answer[$Key]
}

function Read-NovaModuleAnswerSet {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$Questions)

    $answer = [ordered]@{}
    foreach ($question in $Questions.GetEnumerator()) {
        Add-NovaModuleQuestionAnswer -Answer $answer -Key $question.Key -Question $question.Value
    }

    return $answer
}
