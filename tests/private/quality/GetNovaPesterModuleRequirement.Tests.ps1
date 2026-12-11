BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaPesterVersionText' {
    It 'returns the default value when the requested setting is empty' {
        $moduleInfo = [pscustomobject]@{
            ModuleVersion = ''
        }

        $result = Get-NovaPesterVersionText -InputObject $moduleInfo -Name 'ModuleVersion' -DefaultValue '5.7.1'

        $result | Should -Be '5.7.1'
    }
}
