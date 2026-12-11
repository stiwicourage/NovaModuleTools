BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Resolve-NovaPesterProjectPath' {
    It 'returns null when the requested path is blank' {
        Resolve-NovaPesterProjectPath -ProjectRoot $TestDrive -Path $null | Should -BeNullOrEmpty
        Resolve-NovaPesterProjectPath -ProjectRoot $TestDrive -Path '   ' | Should -BeNullOrEmpty
    }

    It 'returns an absolute path unchanged when the requested path is already rooted' {
        $absolutePath = [System.IO.Path]::GetFullPath((Join-Path $TestDrive 'artifacts/coverage.xml'))

        Resolve-NovaPesterProjectPath -ProjectRoot (Join-Path $TestDrive 'project-root') -Path $absolutePath | Should -Be $absolutePath
    }
}
