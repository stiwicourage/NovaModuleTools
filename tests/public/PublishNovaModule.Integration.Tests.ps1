BeforeAll {
    $script:projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    . (Join-Path $script:projectRoot 'tests/TestHelpers/PublicCommandIntegration.ps1')
    Import-NovaPublicCommandIntegrationModule -ProjectRoot $script:projectRoot | Out-Null
}

Describe 'Publish-NovaModule integration' {
    It 'completes a local continuous integration publish after the module session is replaced' {
        $escapedModulePath = (Join-Path $TestDrive 'LocalModules').Replace("'", "''")
        $publishScript = [scriptblock]::Create("Publish-NovaModule -Local -ModuleDirectoryPath '$escapedModulePath' -SkipTests -ContinuousIntegration")

        $result = Invoke-NovaPublicCommandIntegrationInIsolatedSession -ProjectRoot $script:projectRoot -ScriptBlock $publishScript

        $outputText = Get-NovaPublicCommandIntegrationOutputText -Output $result.Output
        $result.ExitCode | Should -Be 0 -Because $outputText
        $outputText | Should -Not -Match 'is not recognized'
        $outputText | Should -Match 'The freshly built dist module is loaded again'
    }

    It 'supports local WhatIf from the built module' {
        {
            Invoke-NovaPublicCommandIntegrationInProjectRoot -ProjectRoot $script:projectRoot -ScriptBlock {
                Publish-NovaModule -Local -WhatIf
            }
        } | Should -Not -Throw
    }
}
