BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaSupportedPesterModuleSpecification' {
    It 'reuses the loaded supported Pester version before considering higher installed versions' {
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{})
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and -not $ListAvailable}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.10.0'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $result = Get-NovaSupportedPesterModuleSpecification -ProjectInfo $projectInfo

        $result.SelectedVersion | Should -Be ([version]'5.7.1')
    }

    It 'selects the highest installed version inside Nova''s supported Pester range' {
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{})
        Mock Get-Module {@()} -ParameterFilter {$Name -eq 'Pester' -and -not $ListAvailable}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.10.1'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.8.0'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.10.0'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.0'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $result = Get-NovaSupportedPesterModuleSpecification -ProjectInfo $projectInfo

        $result.MinimumVersion | Should -Be ([version]'5.7.1')
        $result.MaximumVersion | Should -Be ([version]'5.10.0')
        $result.SelectedVersion | Should -Be ([version]'5.10.0')
    }

    It 'falls back to the default supported Pester range when the manifest does not declare Pester' {
        $projectInfo = [pscustomobject]@{
            Pester = [ordered]@{}
            Manifest = [ordered]@{RequiredModules = @()}
        }
        Mock Get-Module {@()} -ParameterFilter {$Name -eq 'Pester' -and -not $ListAvailable}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $result = Get-NovaSupportedPesterModuleSpecification -ProjectInfo $projectInfo

        $result.MinimumVersion | Should -Be ([version]'5.7.1')
        $result.MaximumVersion | Should -Be ([version]'5.10.0')
        $result.SelectedVersion | Should -Be ([version]'5.7.1')
    }

    It 'stops when project.json declares a wider Pester range than Nova supports' {
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{}) -ManifestRequiredModules @(
            [ordered]@{
                ModuleName = 'Pester'
                ModuleVersion = '5.7.1'
                MaximumVersion = '6.0.0'
            }
        )

        $thrown = $null
        try {
            $null = Get-NovaSupportedPesterModuleSpecification -ProjectInfo $projectInfo
        } catch {
            $thrown = $_
        }

        $thrown | Should -Not -BeNullOrEmpty
        $thrown | Should -Match '5.7.1 through 5.10.0'
        $thrown | Should -Match 'project.json declares Pester from 5.7.1 through 6.0.0'
    }
}

Describe 'Test-NovaPesterModuleVersionSupported' {
    It 'accepts only versions inside Nova''s supported Pester range' {
        $moduleRequirement = Get-NovaPesterModuleRequirement -ProjectInfo (New-TestProjectInfo -PesterSettings ([ordered]@{}))
        $cases = @(
            [pscustomobject]@{Version = '5.7.0'; Expected = $false}
            [pscustomobject]@{Version = '5.7.1'; Expected = $true}
            [pscustomobject]@{Version = '5.10.0'; Expected = $true}
            [pscustomobject]@{Version = '5.10.1'; Expected = $false}
        )

        foreach ($case in $cases) {
            $actual = Test-NovaPesterModuleVersionSupported -Version ([version]$case.Version) -ModuleRequirement $moduleRequirement
            $actual | Should -Be $case.Expected -Because $case.Version
        }
    }

    It 'returns false when the candidate version is null' {
        $moduleRequirement = Get-NovaPesterModuleRequirement -ProjectInfo (New-TestProjectInfo -PesterSettings ([ordered]@{}))

        $result = Test-NovaPesterModuleVersionSupported -Version $null -ModuleRequirement $moduleRequirement

        $result | Should -BeFalse
    }
}
