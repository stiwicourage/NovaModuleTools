BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/release/GetNovaPublishWorkflowContext.ps1')
    . (Join-Path $projectRoot 'src/private/release/GetNovaPublishOptionValue.ps1')
    . (Join-Path $projectRoot 'src/private/release/GetNovaResolvedPublishParameterMap.ps1')

    . (Join-Path $PSScriptRoot 'GetNovaPublishWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaPublishWorkflowContext' {
    It 'builds the workflow context with required fields' {
        $ctx = Get-NovaPublishWorkflowContext -ProjectInfo ([pscustomobject]@{ProjectName='X'}) -PublishOption @{Repository='r'} -WorkflowSettings @{WorkflowName='publish'}
        $ctx.WorkflowName | Should -Be 'publish'
        $ctx.LocalRequested | Should -BeFalse
        $ctx.PublishInvocation.Target | Should -Be 'r'
        $ctx.LocalPublishActivation | Should -BeNullOrEmpty
        $ctx.Operation | Should -Be 'operation'
    }

    It 'includes local publish activation when configured' {
        $ctx = Get-NovaPublishWorkflowContext -ProjectInfo ([pscustomobject]@{ProjectName='X'}) -PublishOption @{Local=$true; ModuleDirectoryPath='/m'} -WorkflowSettings @{WorkflowName='publish'; IncludeLocalPublishActivation=$true}
        $ctx.LocalRequested | Should -BeTrue
        $ctx.LocalPublishActivation | Should -Be 'activation'
    }

    It 'carries workflow parameters and requested flags into the context' {
        $params = @{Name = 'v'}
        $ctx = Get-NovaPublishWorkflowContext -ProjectInfo ([pscustomobject]@{ProjectName='X'}) -PublishOption @{Repository='r'; SkipTests=$true; ContinuousIntegration=$true; OverrideWarning=$true} -WorkflowParams $params -WorkflowSettings @{WorkflowName='publish'}
        $ctx.WorkflowParams.Name | Should -Be 'v'
        $ctx.SkipTestsRequested | Should -BeTrue
        $ctx.ContinuousIntegrationRequested | Should -BeTrue
        $ctx.OverrideWarningRequested | Should -BeTrue
    }
}

Describe 'Test-NovaWorkflowSettingEnabled' {
    It 'returns <Expected> for settings <Settings>' -ForEach @(
        @{ Settings = @{}; Expected = $false }
        @{ Settings = @{Release = $false}; Expected = $false }
        @{ Settings = @{Release = $true}; Expected = $true }
    ) {
        Test-NovaWorkflowSettingEnabled -WorkflowSettings $Settings -Name Release | Should -Be $Expected
    }
}
