BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/release/InvokeNovaReleaseVersionUpdate.ps1')
    function Get-NovaVersionUpdateWorkflowContext
    {
        param($ProjectRoot, [switch]$PreviewRelease, [switch]$ContinuousIntegrationRequested, [switch]$OverrideWarningRequested)
    }
    function Import-NovaBuiltModuleForCi
    {
        param($ProjectInfo)
    }
    function Complete-NovaModuleVersionUpdate
    {
        param($WorkflowContext, [switch]$ShouldRun, [switch]$WhatIfEnabled)
    }
}

Describe 'Invoke-NovaReleaseVersionUpdate' {
    It 'runs the version workflow directly with the CI flag and without replacing the module session' {
        Mock Get-NovaVersionUpdateWorkflowContext { [pscustomobject]@{ Ci = [bool]$ContinuousIntegrationRequested } }
        Mock Complete-NovaModuleVersionUpdate { return $WorkflowContext }
        Mock Import-NovaBuiltModuleForCi { }

        $result = Invoke-NovaReleaseVersionUpdate -VersionParams @{ Path = $TestDrive; ContinuousIntegration = $true }

        $result.Ci | Should -BeTrue
        Assert-MockCalled Complete-NovaModuleVersionUpdate -Times 1 -ParameterFilter { $ShouldRun -and -not $WhatIfEnabled }
        Assert-MockCalled Import-NovaBuiltModuleForCi -Times 0
    }

    It 'plans without applying in WhatIf mode' {
        Mock Get-NovaVersionUpdateWorkflowContext { [pscustomobject]@{ } }
        Mock Complete-NovaModuleVersionUpdate { }

        $null = Invoke-NovaReleaseVersionUpdate -VersionParams @{ Path = $TestDrive; WhatIf = $true }

        Assert-MockCalled Complete-NovaModuleVersionUpdate -Times 1 -ParameterFilter { -not $ShouldRun -and $WhatIfEnabled }
    }
}
