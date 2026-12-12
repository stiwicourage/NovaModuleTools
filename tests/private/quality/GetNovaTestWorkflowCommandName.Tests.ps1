BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/GetNovaTestWorkflowCommandName.ps1')
}

Describe 'Get-NovaTestWorkflowCommandName' {
    It 'returns the command name from the workflow context' {
        Get-NovaTestWorkflowCommandName -WorkflowContext ([pscustomobject]@{CommandName = 'Test-NovaBuild'}) | Should -Be 'Test-NovaBuild'
    }

    It 'defaults to Invoke-NovaTest when the command name is <Name>' -ForEach @(
        @{Name = 'missing'; WorkflowContext = [pscustomobject]@{}}
        @{Name = 'blank'; WorkflowContext = [pscustomobject]@{CommandName = '  '}}
    ) {
        Get-NovaTestWorkflowCommandName -WorkflowContext $WorkflowContext | Should -Be 'Invoke-NovaTest'
    }
}
