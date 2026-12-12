BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Assert-NovaPesterAvailable' {
    BeforeEach {
        $script:lastImportModuleRequest = $null
        Mock Get-Module {
            @()
        } -ParameterFilter {$Name -eq 'Pester' -and -not $ListAvailable}
        Mock Import-Module {
            $script:lastImportModuleRequest = [pscustomobject]@{
                FullyQualifiedName = $PSBoundParameters.FullyQualifiedName
                Force = $PSBoundParameters.Force
            }
        }
    }

    It 'stops with Nova.Dependency.PesterDependencyMissing when Pester is missing' {
        Mock Get-Module {@()} -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}
        {Assert-NovaPesterAvailable -ProjectInfo (New-TestProjectInfo -PesterSettings ([ordered]@{}))} | Should -Throw
    }

    It 'stops when only unsupported Pester 6.x versions are installed' {
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'6.0.0'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $thrown = $null
        try {
            Assert-NovaPesterAvailable -ProjectInfo (New-TestProjectInfo -PesterSettings ([ordered]@{}))
        } catch {
            $thrown = $_
        }

        $thrown | Should -Not -BeNullOrEmpty
        $thrown | Should -Match '5.7.1 through 5.10.0'
        $thrown | Should -Match '6.0.0'
    }

    It 'returns the selected supported Pester specification when Pester is available' {
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.10.0'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $result = Assert-NovaPesterAvailable -ProjectInfo (New-TestProjectInfo -PesterSettings ([ordered]@{}))

        $result.SelectedVersion | Should -Be ([version]'5.10.0')
        $result.FullyQualifiedName.RequiredVersion | Should -Be '5.10.0'
    }
}
