BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaDiscoveredTestPathState' {
    It 'returns discovered-test state when build-validation tests are present' {
        $result = Get-NovaDiscoveredTestPathState -RunPath @('/tmp/project/tests/public/Get-Thing.Integration.Tests.ps1') -ProjectInfo ([pscustomobject]@{
                TestsDir = '/tmp/project/tests'
                ProjectName = 'NovaProject'
            }) -WorkflowProfile ([pscustomobject]@{
                Mode = 'BuildValidation'
                IncludePattern = '*.Integration.Tests.ps1'
            })

        $result.HasDiscoveredTests | Should -BeTrue
        $result.MessageLines | Should -BeNullOrEmpty
    }

    It 'returns discovered-test state for unit-test workflows when no tests are discovered' {
        $result = Get-NovaDiscoveredTestPathState -RunPath @() -ProjectInfo ([pscustomobject]@{
                TestsDir = '/tmp/project/tests'
                ProjectName = 'NovaProject'
            }) -WorkflowProfile ([pscustomobject]@{
                Mode = 'Unit'
                IncludePattern = '*.Tests.ps1'
            })

        $result.HasDiscoveredTests | Should -BeTrue
        $result.MessageLines | Should -BeNullOrEmpty
    }

    It 'returns the Nova build-validation guidance when no integration tests are discovered' {
        $result = Get-NovaDiscoveredTestPathState -RunPath @() -ProjectInfo ([pscustomobject]@{
                TestsDir = '/tmp/project/tests'
                ProjectName = 'NovaProject'
            }) -WorkflowProfile ([pscustomobject]@{
                Mode = 'BuildValidation'
                IncludePattern = '*.Integration.Tests.ps1'
            })

        $result.HasDiscoveredTests | Should -BeFalse
        $result.MessageLines[0] | Should -Be "No build-validation integration tests matching '*.Integration.Tests.ps1' were discovered for NovaProject."
        $expectedExamplePath = Join-Path '/tmp/project/tests' 'public/Get-CommandName.Integration.Tests.ps1'
        $result.MessageLines[1] | Should -Be "Test-NovaBuild expects build-validation tests under the tests folder, for example $expectedExamplePath."
    }
}
