BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/release/InvokeNovaReleaseWorkflow.ps1')
    . (Join-Path $projectRoot 'src/private/release/WriteNovaReleaseWorkflowResolvedResult.ps1')
}

Describe 'Write-NovaReleaseWorkflowResolvedResult' {
    BeforeEach {
        $script:lines = [System.Collections.Generic.List[string]]::new()
        $script:writer = {param($Text, $color) $script:lines.Add("$Text|$color")}
        $script:result = [pscustomobject]@{
            ProjectInfo = [pscustomobject]@{ProjectName = 'Demo'}
            PublishTarget = '/modules'
            SkipTestsRequested = $false
            NextStepLines = @('Next step:', 'Do something')
            WhatIfEnabled = $false
        }
    }

    It 'writes a green released message with the resolved version followed by target and next steps' {
        Write-NovaReleaseWorkflowResolvedResult -Output (Get-NovaReleaseWorkflowOutput -Result $script:result -VersionResult ([pscustomobject]@{ NewVersion = '1.2.3' })) -MessageWriter $script:writer

        $script:lines[0] | Should -Match '^Released Nova module: Demo.*\|Green$'
        $script:lines[1..3] | Should -Be @('Publish target: /modules|', 'Next step:|', 'Do something|')
    }

    It 'writes a plan-ready message in WhatIf mode' {
        $script:result.WhatIfEnabled = $true

        Write-NovaReleaseWorkflowResolvedResult -Output (Get-NovaReleaseWorkflowOutput -Result $script:result -VersionResult $null) -MessageWriter $script:writer

        $script:lines[0] | Should -Be 'Release plan ready for Demo|Green'
    }

    It 'adds the skip-tests and restored-module lines between the target and next steps' {
        $script:result.SkipTestsRequested = $true

        Write-NovaReleaseWorkflowResolvedResult -Output (Get-NovaReleaseWorkflowOutput -Result $script:result -VersionResult $null -ShouldRestoreBuiltModule) -MessageWriter $script:writer

        $script:lines[1..5] | Should -Be @(
            'Publish target: /modules|'
            'Pre-release tests were skipped for this run.|'
            'The freshly built dist module is loaded again for later commands in this session.|'
            'Next step:|'
            'Do something|'
        )
    }
}

Describe 'Get-NovaReleaseWorkflowDetailLine' {
    It 'returns only the target and next steps by default' {
        $result = [pscustomobject]@{PublishTarget = '/m'; SkipTestsRequested = $false; NextStepLines = @('n1')}

        Get-NovaReleaseWorkflowDetailLine -Result $result | Should -Be @('Publish target: /m', 'n1')
    }
}

Describe 'Get-NovaReleaseWorkflowResultVersion' {
    It 'returns null when no version result is available' {
        Get-NovaReleaseWorkflowResultVersion -VersionResult $null | Should -BeNullOrEmpty
    }

    It 'prefers NewVersion when the version result exposes it' {
        Get-NovaReleaseWorkflowResultVersion -VersionResult ([pscustomobject]@{NewVersion = '1.2.3'; Version = '1.2.2'}) | Should -Be '1.2.3'
    }

    It 'falls back to Version when NewVersion is not present' {
        Get-NovaReleaseWorkflowResultVersion -VersionResult ([pscustomobject]@{Version = '1.2.3'}) | Should -Be '1.2.3'
    }

    It 'returns null when the version result has no version-like properties' {
        Get-NovaReleaseWorkflowResultVersion -VersionResult ([pscustomobject]@{Other = 'x'}) | Should -BeNullOrEmpty
    }
}
