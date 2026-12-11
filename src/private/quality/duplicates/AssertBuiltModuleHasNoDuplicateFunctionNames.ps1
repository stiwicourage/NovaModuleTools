function Assert-BuiltModuleHasNoDuplicateFunctionName {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $psm1Path = $ProjectInfo.ModuleFilePSM1
    $topLevelFunctions = @(Get-NovaBuiltModuleTopLevelFunction -Psm1Path $psm1Path)
    $duplicates = Get-DuplicateFunctionGroup -FunctionAst $topLevelFunctions

    if (-not $duplicates) {
        return
    }

    $sourceFiles = Get-ProjectScriptFile -ProjectInfo $ProjectInfo
    $sourceIndex = Get-FunctionSourceIndex -File $sourceFiles

    $errorText = Format-DuplicateFunctionErrorMessage -Psm1Path $psm1Path -DuplicateGroup $duplicates -SourceIndex $sourceIndex
    Stop-NovaOperation -Message $errorText -ErrorId 'Nova.Validation.BuiltModuleDuplicateFunctionName' -Category InvalidData -TargetObject $psm1Path
}

function Get-NovaBuiltModuleTopLevelFunction {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][string]$Psm1Path)

    $topLevelFunctions = @(Get-TopLevelFunctionAst -Ast (Get-NovaBuiltModuleAst -Psm1Path $Psm1Path))
    if ($topLevelFunctions.Count -eq 0) {
        Stop-NovaOperation -Message 'No functions found to build. Add a function to the source file.' -ErrorId 'Nova.Workflow.BuiltModuleFunctionListEmpty' -Category InvalidOperation -TargetObject $Psm1Path
    }

    return $topLevelFunctions
}

function Get-NovaBuiltModuleAst {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.Language.Ast])]
    param([Parameter(Mandatory)][string]$Psm1Path)

    if (-not (Test-Path -LiteralPath $Psm1Path)) {
        Stop-NovaOperation -Message "Built module file not found: $Psm1Path" -ErrorId 'Nova.Environment.BuiltModuleFileNotFound' -Category ObjectNotFound -TargetObject $Psm1Path
    }

    $parsed = Get-PowerShellAstFromFile -Path $Psm1Path
    Assert-NovaBuiltModuleParsedWithoutError -Parsed $parsed -Psm1Path $Psm1Path

    return $parsed.Ast
}

function Assert-NovaBuiltModuleParsedWithoutError {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Parsed, [Parameter(Mandatory)][string]$Psm1Path)

    if ($Parsed.Errors -and $Parsed.Errors.Count -gt 0) {
        $messages = @($Parsed.Errors | ForEach-Object {$_.Message}) -join '; '
        Stop-NovaOperation -Message "Built module contains parse errors and cannot be validated for duplicates. File: $Psm1Path. Errors: $messages" -ErrorId 'Nova.Configuration.BuiltModuleDuplicateValidationParseFailed' -Category ParserError -TargetObject $Psm1Path
    }
}
