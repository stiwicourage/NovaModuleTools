BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/cli/GetNovaCliCommandHelpDefinition.ps1')

    . (Join-Path $PSScriptRoot 'GetNovaCliCommandHelpDefinition.TestSupport.ps1')
}

Describe 'Get-NovaCliHelpCommandNameList' {
    It 'returns the known CLI command names' {
        $names = Get-NovaCliHelpCommandNameList
        $names | Should -Contain 'init'
        $names | Should -Contain 'copilot'
        $names | Should -Contain 'release'
        $names | Should -Contain 'notification'
    }
}

Describe 'Get-NovaCliCommandHelpFilePath' {
    It 'composes the cli/help resource path' {
        Get-NovaCliCommandHelpFilePath -Command 'build' | Should -Be 'cli/help/build.psd1'
    }
}

Describe 'Get-NovaCliCommandHelpDefinition' {
    It 'throws for unknown commands' {
        {Get-NovaCliCommandHelpDefinition -Command 'unknown-cmd'} | Should -Throw '*Unknown command*'
    }

    It 'imports the .psd1 definition when the command is known' {
        $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid())
        New-Item -ItemType Directory -Path $tempDir | Out-Null
        $file = Join-Path $tempDir 'init.psd1'
        Set-Content -LiteralPath $file -Value "@{Summary = 'init help'}"
        try {
            Mock Get-ResourceFilePath {return $file}
            (Get-NovaCliCommandHelpDefinition -Command 'init').Summary | Should -Be 'init help'
        } finally {
            Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Describe 'nova test help definition' {
    BeforeAll {
        $script:testHelp = Import-PowerShellDataFile -LiteralPath (Join-Path $projectRoot 'src/resources/cli/help/test.psd1')
        $script:buildOption = $script:testHelp.Options | Where-Object { $_.Long -eq '--build' }
        $script:buildExample = $script:testHelp.Examples | Where-Object { $_.Command -eq 'nova test --build' }
    }

    It 'describes --build as the build-validation integration tests run by Test-NovaBuild' {
        $script:buildOption.Description | Should -Match 'build-validation integration tests'
        $script:buildOption.Description | Should -Match 'Test-NovaBuild'
        $script:buildOption.Description | Should -Not -Match '^Build the project before'
    }

    It 'documents the --build example as build validation' {
        $script:buildExample.Description | Should -Match 'build-validation'
    }

    It 'explains the nova test to Invoke-NovaTest mapping in the description' {
        ($script:testHelp.Description -join ' ') | Should -Match 'Invoke-NovaTest'
    }

    It 'does not claim that --build rebuilds the project before the test workflow' {
        ($script:testHelp.Description -join ' ') | Should -Not -Match 'rebuild the project before'
    }
}
