function Get-NovaModuleInitializationLayoutField {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][string]$BasePath, [Parameter(Mandatory)][System.Collections.IDictionary]$AnswerSet)

    $layout = Get-NovaModuleScaffoldLayout -Path $BasePath -ProjectName $AnswerSet.ProjectName
    return @{Layout = $layout; Target = $layout.Project; Action = 'Create Nova module scaffold'}
}

function Get-NovaModuleInitializationWorkflowContext {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [switch]$Example)

    $basePath = Resolve-NovaModuleScaffoldBasePath -Path $Path
    $questionSet = Get-NovaModuleQuestionSet -Example:$Example
    Invoke-NovaModuleUpdateNotificationSafely
    $answerSet = Read-NovaModuleAnswerSet -Questions $questionSet
    $layoutField = Get-NovaModuleInitializationLayoutField -BasePath $basePath -AnswerSet $answerSet

    return [pscustomobject]($layoutField + @{BasePath = $basePath; QuestionSet = $questionSet; AnswerSet = $answerSet; Example = $Example.IsPresent})
}
