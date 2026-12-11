function Get-TopLevelFunctionAst {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][System.Management.Automation.Language.Ast]$Ast)

    $all = @($Ast.FindAll({
        param($n)
        $n -is [System.Management.Automation.Language.FunctionDefinitionAst]
    }, $true))

    return @($all | Where-Object -FilterScript {-not (Test-NovaNestedFunctionAst -Candidate $_ -FunctionAst $all)})
}

function Test-NovaNestedFunctionAst {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][object]$Candidate, [Parameter(Mandatory)][object[]]$FunctionAst)

    $enclosing = $FunctionAst | Where-Object -FilterScript {
        $_.Extent.StartOffset -lt $Candidate.Extent.StartOffset -and $_.Extent.EndOffset -gt $Candidate.Extent.EndOffset
    }

    return $null -ne ($enclosing | Select-Object -First 1)
}
