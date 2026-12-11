BeforeAll {
    . (Join-Path $PSScriptRoot 'GetNovaTestWorkflowContext.TestSupport.ps1')
}

Describe 'Get-NovaPesterSettingValue' {
    It 'returns null for null input' {
        Get-NovaPesterSettingValue -InputObject $null -Name 'X' | Should -BeNullOrEmpty
    }

    It 'reads from IDictionary by key' {
        Get-NovaPesterSettingValue -InputObject @{X = 'value'} -Name 'X' | Should -Be 'value'
    }

    It 'reads named property from PSCustomObject' {
        Get-NovaPesterSettingValue -InputObject ([pscustomobject]@{X = 'value'}) -Name 'X' | Should -Be 'value'
    }
}
