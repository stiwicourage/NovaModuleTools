BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/update/WriteNovaUpdateLookupUnavailableWarning.ps1')
}

Describe 'Write-NovaUpdateLookupUnavailableWarning' {
    It 'explains that PSModuleUpdate is missing and suggests the Nova update commands' {
        Mock Write-Warning { }

        Write-NovaUpdateLookupUnavailableWarning

        Assert-MockCalled Write-Warning -Times 1 -Exactly -ParameterFilter {
            $Message -match 'PSModuleUpdate' -and
                    $Message -match 'PS> Update-NovaModuleTool' -and
                    $Message -match '% nova update'
        }
    }
}
