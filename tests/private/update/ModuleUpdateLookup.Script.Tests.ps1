BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    $script:lookupScript = [scriptblock]::Create((Get-Content -LiteralPath (Join-Path $projectRoot 'src/resources/update/ModuleUpdateLookup.ps1.txt') -Raw))

    # Import-Module and Get-Module are faked only inside this scope because Pester itself relies on them.
    function Invoke-LookupScriptWithFakes
    {
        param([bool]$IncludePrerelease, [object]$InstalledModule, [bool]$PmuAvailable = $true, [object]$TargetVersions)

        $script:calls = [System.Collections.Generic.List[string]]::new()
        & {
            function Import-Module
            {
                param([string]$Name, [version]$MinimumVersion, $ErrorAction)
                $script:calls.Add("Import-Module $Name $MinimumVersion")
                if (-not $PmuAvailable)
                {
                    throw 'not installed'
                }
            }
            function Get-Module
            {
                param([string]$Name, [switch]$ListAvailable) $InstalledModule
            }
            function Find-Module
            {
                $script:calls.Add('Find-Module')
            }
            function Get-PSModuleUpdate
            {
                param($Module, [string]$Repository, [hashtable]$Policy, $ErrorAction)
                $script:calls.Add("Get-PSModuleUpdate $Repository $( $Policy.Channel )")
                [pscustomobject]@{ TargetVersion = $TargetVersions[$Policy.Channel] }
            }

            & $script:lookupScript 'NovaModuleTools' $IncludePrerelease
        }
    }
}

Describe 'ModuleUpdateLookup.ps1.txt' {
    BeforeEach {
        $script:installed = [pscustomobject]@{ Name = 'NovaModuleTools'; Version = [version]'3.5.1' }
        $script:targets = @{ Stable = '3.5.2'; IncludePrerelease = '3.6.0-preview' }
    }

    It 'resolves the stable version through PSModuleUpdate instead of Find-Module' {
        $result = Invoke-LookupScriptWithFakes -IncludePrerelease $false -InstalledModule $script:installed -TargetVersions $script:targets

        $result.SourceRepository | Should -Be 'PSGallery'
        $result.Stable.Version | Should -Be '3.5.2'
        $result.Stable.Channel | Should -Be 'Stable'
        $result.Stable.ModuleName | Should -Be 'NovaModuleTools'
        $result.Prerelease | Should -BeNullOrEmpty
        $script:calls | Should -Be @('Import-Module PSModuleUpdate 1.0.0', 'Get-PSModuleUpdate PSGallery Stable')
    }

    It 'also resolves the prerelease version when prerelease notifications are enabled' {
        $result = Invoke-LookupScriptWithFakes -IncludePrerelease $true -InstalledModule $script:installed -TargetVersions $script:targets

        $result.Stable.Version | Should -Be '3.5.2'
        $result.Prerelease.Version | Should -Be '3.6.0-preview'
        $result.Prerelease.Channel | Should -Be 'Prerelease'
        $script:calls | Should -Contain 'Get-PSModuleUpdate PSGallery IncludePrerelease'
        $script:calls | Should -Not -Contain 'Find-Module'
    }

    It 'reports no stable candidate when PSModuleUpdate finds no target' {
        $result = Invoke-LookupScriptWithFakes -IncludePrerelease $false -InstalledModule $script:installed -TargetVersions @{ }

        $result.Stable | Should -BeNullOrEmpty
    }

    It 'returns nothing when the module is not installed for PSModuleUpdate to plan' {
        Invoke-LookupScriptWithFakes -IncludePrerelease $false -InstalledModule $null -TargetVersions $script:targets | Should -BeNullOrEmpty
        $script:calls | Should -Not -Contain 'Get-PSModuleUpdate PSGallery Stable'
    }

    It 'flags that PSModuleUpdate is unavailable without planning when it cannot be imported' {
        $result = Invoke-LookupScriptWithFakes -IncludePrerelease $false -InstalledModule $script:installed -PmuAvailable $false -TargetVersions $script:targets

        $result.PmuUnavailable | Should -BeTrue
        $script:calls | Should -Not -Contain 'Get-PSModuleUpdate PSGallery Stable'
    }
}
