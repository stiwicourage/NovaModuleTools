BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/release/InvokeNovaPublishWorkflow.ps1')
    . (Join-Path $projectRoot 'src/private/release/GetNovaPublishWorkflowResolvedResult.ps1')
}

Describe 'Get-NovaPublishWorkflowResolvedResult' {
    BeforeEach {
        Mock Get-NovaPublishWorkflowStatusMessage {'Published Nova module: Demo'}
        Mock Get-NovaPublishWorkflowNextStepLine {@('Next step:', 'Do something')}
    }

    It 'collects status, target, skip-tests flag, manifest path and next steps' {
        $context = [pscustomobject]@{
            PublishInvocation = [pscustomobject]@{Target = '/modules'}
            SkipTestsRequested = $true
            LocalPublishActivation = [pscustomobject]@{ManifestPath = '/modules/Demo.psd1'}
        }

        $result = Get-NovaPublishWorkflowResolvedResult -WorkflowContext $context

        $result.StatusMessage | Should -Be 'Published Nova module: Demo'
        $result.PublishTarget | Should -Be '/modules'
        $result.SkipTestsRequested | Should -BeTrue
        $result.LocalManifestPath | Should -Be '/modules/Demo.psd1'
        $result.NextStepLines | Should -Be @('Next step:', 'Do something')
    }

    It 'leaves the manifest path empty when no local publish activation exists' {
        $context = [pscustomobject]@{PublishInvocation = [pscustomobject]@{Target = '/modules'}; SkipTestsRequested = $false}

        (Get-NovaPublishWorkflowResolvedResult -WorkflowContext $context).LocalManifestPath | Should -BeNullOrEmpty
    }
}

Describe 'Get-NovaPublishWorkflowLocalManifestPath' {
    It 'returns null when the context has no LocalPublishActivation property' {
        Get-NovaPublishWorkflowLocalManifestPath -WorkflowContext ([pscustomobject]@{}) | Should -BeNullOrEmpty
    }

    It 'returns null when LocalPublishActivation is null' {
        Get-NovaPublishWorkflowLocalManifestPath -WorkflowContext ([pscustomobject]@{LocalPublishActivation = $null}) | Should -BeNullOrEmpty
    }

    It 'returns the manifest path from the activation' {
        $context = [pscustomobject]@{LocalPublishActivation = @{ManifestPath = '/m/Demo.psd1'}}

        Get-NovaPublishWorkflowLocalManifestPath -WorkflowContext $context | Should -Be '/m/Demo.psd1'
    }
}

Describe 'Get-NovaPublishWorkflowPropertyValue' {
    It 'returns the value from a dictionary when the key exists' {
        $dict = @{Name = 'test-value'}
        Get-NovaPublishWorkflowPropertyValue -InputObject $dict -Name 'Name' | Should -Be 'test-value'
    }

    It 'returns null from a dictionary when the key does not exist' {
        $dict = @{Other = 'test-value'}
        Get-NovaPublishWorkflowPropertyValue -InputObject $dict -Name 'Missing' | Should -BeNullOrEmpty
    }

    It 'returns null when a PSObject does not have the named property' {
        $obj = [pscustomobject]@{Exists = 'yes'}
        Get-NovaPublishWorkflowPropertyValue -InputObject $obj -Name 'Missing' | Should -BeNullOrEmpty
    }
}
