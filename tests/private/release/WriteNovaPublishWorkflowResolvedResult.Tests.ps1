BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/release/WriteNovaPublishWorkflowResolvedResult.ps1')
}

Describe 'Write-NovaPublishWorkflowResolvedResult' {
    BeforeEach {
        $script:lines = [System.Collections.Generic.List[string]]::new()
        $script:writer = {param($Text, $color) $script:lines.Add($Text)}
        $script:result = [pscustomobject]@{
            StatusMessage = 'Published Nova module: Demo'
            PublishTarget = '/modules'
            SkipTestsRequested = $false
            LocalManifestPath = '/modules/Demo.psd1'
            NextStepLines = @('Next step:', 'Do something')
        }
    }

    It 'writes status, target and next steps in order' {
        Write-NovaPublishWorkflowResolvedResult -Result $script:result -MessageWriter $script:writer

        $script:lines | Should -Be @('Published Nova module: Demo', 'Publish target: /modules', 'Next step:', 'Do something')
    }

    It 'writes the status message in green' {
        $colors = [System.Collections.Generic.List[string]]::new()
        $writer = {param($Text, $color) $colors.Add("$Text|$color")}

        Write-NovaPublishWorkflowResolvedResult -Result $script:result -MessageWriter $writer

        $colors[0] | Should -Be 'Published Nova module: Demo|Green'
    }

    It 'adds the skip-tests, imported-module and restored-module lines before the next steps' {
        $script:result.SkipTestsRequested = $true
        $optionalLines = Get-NovaPublishWorkflowOptionalMessageLine -Result $script:result -ImportedLocalModule -RestoredBuiltModule

        Write-NovaPublishWorkflowResolvedResult -Result $script:result -MessageWriter $script:writer -OptionalLine $optionalLines

        $script:lines | Should -Be @(
            'Published Nova module: Demo'
            'Publish target: /modules'
            'Pre-publish tests were skipped for this run.'
            'The published local module is loaded from /modules/Demo.psd1.'
            'The freshly built dist module is loaded again for later commands in this session.'
            'Next step:'
            'Do something'
        )
    }

    It 'omits the imported-module line when no manifest path is known' {
        $script:result.LocalManifestPath = $null

        $optionalLines = @(Get-NovaPublishWorkflowOptionalMessageLine -Result $script:result -ImportedLocalModule)

        $optionalLines.Count | Should -Be 0
    }
}
