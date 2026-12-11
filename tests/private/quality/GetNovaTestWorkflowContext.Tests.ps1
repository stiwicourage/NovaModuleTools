BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaTestWorkflowContext' {
    BeforeEach {
        $script:lastRunPathRequest = $null
        $script:lastResultPathRequest = $null
        $script:lastExecutionConfigurationRequest = $null
        $script:lastImportModuleRequest = $null

        Mock Test-ProjectSchema {}
        Mock Get-Module {
            @()
        } -ParameterFilter {$Name -eq 'Pester' -and -not $ListAvailable}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.10.0'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}
        Mock Import-Module {
            $script:lastImportModuleRequest = [pscustomobject]@{
                FullyQualifiedName = $PSBoundParameters.FullyQualifiedName
                Force = $PSBoundParameters.Force
            }
        }
        Mock Get-Command {[pscustomobject]@{ScriptBlock = {}}} -ParameterFilter {$CommandType -eq 'Function'}
    }

    It 'configures unit-test execution with coverage enabled and integration tests excluded' {
        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{
            CodeCoverage = [ordered]@{
                Enabled = $true
                CoveragePercentTarget = 99
            }
        })

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}

        $result = Get-NovaTestWorkflowContext -TestOption @{TestMode = 'Unit'} -BoundParameters @{}

        $result.BuildRequested | Should -BeFalse
        $result.CommandName | Should -Be 'Invoke-NovaTest'
        $result.PesterConfig.CodeCoverage.CoveragePercentTarget | Should -Be 99
        $result.PesterConfig.CodeCoverage.OutputPath | Should -Be (Join-Path $projectInfo.ProjectRoot 'artifacts/coverage.xml')
        $result.PesterConfig.PesterModuleSpecification.SelectedVersion | Should -Be ([version]'5.10.0')
        $result.PesterModuleSpecification.SelectedVersion | Should -Be ([version]'5.10.0')
        $result.PesterSettings.CodeCoverage.Enabled | Should -BeTrue
        $script:lastRunPathRequest.IncludePattern | Should -Be '*.Tests.ps1'
        $script:lastRunPathRequest.ExcludePattern | Should -Be @('*.Integration.Tests.ps1')
        $script:lastResultPathRequest.FileName | Should -Be 'UnitTestResults.xml'
        $result.PesterModuleSpecification.FullyQualifiedName.ModuleName | Should -Be 'Pester'
        $result.PesterModuleSpecification.FullyQualifiedName.RequiredVersion | Should -Be '5.10.0'
        $result.Operation | Should -Be 'Run unit tests and write test results'
    }

    It 'selects the highest supported Pester 5.x version when Pester 6 is also installed' {
        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{})

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'6.0.0'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.10.0'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $result = Get-NovaTestWorkflowContext -TestOption @{TestMode = 'Unit'} -BoundParameters @{}

        $result.PesterModuleSpecification.SelectedVersion | Should -Be ([version]'5.10.0')
        $result.PesterConfig.PesterModuleSpecification.SelectedVersion | Should -Be ([version]'5.10.0')
        $result.PesterModuleSpecification.FullyQualifiedName.RequiredVersion | Should -Be '5.10.0'
    }

    It 'reuses the already loaded supported Pester version instead of switching versions mid-session' {
        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{})

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and -not $ListAvailable}
        Mock Get-Module {
            @(
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.8.0'}
                [pscustomobject]@{Name = 'Pester'; Version = [version]'5.7.1'}
            )
        } -ParameterFilter {$Name -eq 'Pester' -and $ListAvailable}

        $result = Get-NovaTestWorkflowContext -TestOption @{TestMode = 'Unit'} -BoundParameters @{}

        $result.PesterModuleSpecification.SelectedVersion | Should -Be ([version]'5.7.1')
        $result.PesterModuleSpecification.FullyQualifiedName.RequiredVersion | Should -Be '5.7.1'
        Assert-MockCalled Import-Module -Times 1 -ParameterFilter {$FullyQualifiedName.RequiredVersion -eq '5.7.1' -and $Force}
    }

    It 'configures build-validation execution with coverage disabled and integration-only test discovery' {
        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{
            CodeCoverage = [ordered]@{
                Enabled = $true
                CoveragePercentTarget = 99
            }
        })

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}

        $result = Get-NovaTestWorkflowContext -TestOption @{TestMode = 'BuildValidation'} -BoundParameters @{OverrideWarning = $true}

        $result.BuildRequested | Should -BeTrue
        $result.CommandName | Should -Be 'Test-NovaBuild'
        $result.OverrideWarningRequested | Should -BeTrue
        $result.PesterConfig.CodeCoverage.Enabled | Should -BeFalse
        $result.PesterConfig.CodeCoverage.Path | Should -BeNullOrEmpty
        $result.PesterSettings.CodeCoverage.Enabled | Should -BeFalse
        $script:lastRunPathRequest.IncludePattern | Should -Be '*.Integration.Tests.ps1'
        $script:lastRunPathRequest.ExcludePattern | Should -Be @()
        $script:lastResultPathRequest.FileName | Should -Be 'TestResults.xml'
        $result.Operation | Should -Be 'Build project, run build-validation integration tests, and write test results'
    }

    It 'returns a skip state with actionable guidance when build-validation tests are missing' {
        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{})

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}
        Mock Get-NovaPesterRunPath {@()}

        $result = Get-NovaTestWorkflowContext -TestOption @{TestMode = 'BuildValidation'} -BoundParameters @{}

        $result.TestsDiscovered | Should -BeFalse
        $result.TestDiscoveryMessageLines | Should -HaveCount 4
        $result.TestDiscoveryMessageLines[0] | Should -Be "No build-validation integration tests matching '*.Integration.Tests.ps1' were discovered for NovaProject."
        $result.TestDiscoveryMessageLines[3] | Should -Be 'Use Invoke-NovaTest for unit tests and Test-NovaBuild for build-validation integration tests.'
    }

    It 'expands configured coverage paths into concrete source files rooted at the selected project' {
        $projectRoot = Join-Path $TestDrive 'coverage-project'
        foreach ($relativePath in @(
            'src/public/GetAlpha.ps1'
            'src/private/GetBeta.ps1'
            'src/private/quality/GetGamma.ps1'
            'src/private/quality/duplicates/GetDelta.ps1'
            'src/classes/NovaThing.ps1'
        )) {
            $filePath = Join-Path $projectRoot $relativePath
            New-Item -ItemType Directory -Path (Split-Path -Parent $filePath) -Force | Out-Null
            Set-Content -LiteralPath $filePath -Value '# test'
        }

        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -ProjectRoot $projectRoot -PesterSettings ([ordered]@{
            CodeCoverage = [ordered]@{
                Enabled = $true
                Path = @(
                    'src/public/*.ps1'
                    'src/private/**/*.ps1'
                    'src/classes/*.ps1'
                )
            }
        })

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}

        $result = Get-NovaTestWorkflowContext -TestOption @{TestMode = 'Unit'} -BoundParameters @{}

        $result.PesterConfig.CodeCoverage.Path | Should -Be @(
            (Join-Path $projectRoot 'src/public/GetAlpha.ps1')
            (Join-Path $projectRoot 'src/private/GetBeta.ps1')
            (Join-Path $projectRoot 'src/private/quality/duplicates/GetDelta.ps1')
            (Join-Path $projectRoot 'src/private/quality/GetGamma.ps1')
            (Join-Path $projectRoot 'src/classes/NovaThing.ps1')
        )
        $result.PesterConfig.CodeCoverage.OutputPath | Should -Be (Join-Path $projectRoot 'artifacts/coverage.xml')
    }

    It 'forwards the guarded Pester configuration override to the execution configuration initializer' {
        $pesterConfig = New-TestPesterConfig
        $projectInfo = New-TestProjectInfo -PesterSettings ([ordered]@{})
        $containerOverride = [pscustomobject]@{
            Type = 'File'
            Item = (Join-Path $projectInfo.ProjectRoot 'tests/Example.Tests.ps1')
            Data = @{ Credential = 'placeholder' }
        }
        $override = @{
            Run = @{
                Container = @($containerOverride)
            }
        }

        Mock Get-NovaProjectInfo {$projectInfo}
        Mock New-PesterConfiguration {$pesterConfig}

        $null = Get-NovaTestWorkflowContext -TestOption @{
            TestMode = 'Unit'
            OutputVerbosity = 'Diagnostic'
            OutputRenderMode = 'Ansi'
            PesterConfigurationOverride = $override
        } -BoundParameters @{}

        $script:lastExecutionConfigurationRequest.ExecutionOption.Keys | Sort-Object | Should -Be @(
            'OutputRenderMode'
            'OutputVerbosity'
            'PesterConfigurationOverride'
            'ProjectRoot'
        )
        $script:lastExecutionConfigurationRequest.ExecutionOption.ProjectRoot | Should -Be $projectInfo.ProjectRoot
        $script:lastExecutionConfigurationRequest.ExecutionOption.OutputVerbosity | Should -Be 'Diagnostic'
        $script:lastExecutionConfigurationRequest.ExecutionOption.OutputRenderMode | Should -Be 'Ansi'
        $script:lastExecutionConfigurationRequest.ExecutionOption.PesterConfigurationOverride | Should -Be $override
    }
}
