BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
}

Describe 'Get-NovaPropertyValue' {
    It 'returns $null when the input object is null' {
        Get-NovaPropertyValue -InputObject $null -Name 'Anything' | Should -BeNullOrEmpty
    }

    It 'returns the named property value from an object' {
        Get-NovaPropertyValue -InputObject ([pscustomobject]@{Name = 'value'}) -Name 'Name' | Should -Be 'value'
    }

    It 'returns $null when the object does not have the named property' {
        Get-NovaPropertyValue -InputObject ([pscustomobject]@{Other = 1}) -Name 'Name' | Should -BeNullOrEmpty
    }

    It 'returns the named entry from a dictionary' {
        Get-NovaPropertyValue -InputObject ([ordered]@{Name = 'value'}) -Name 'Name' | Should -Be 'value'
    }

    It 'returns $null when the dictionary does not contain the named key' {
        Get-NovaPropertyValue -InputObject ([ordered]@{Other = 1}) -Name 'Name' | Should -BeNullOrEmpty
    }
}

Describe 'Get-NovaDictionaryValue' {
    It 'returns the value for an existing key and $null for a missing key' {
        $dictionary = @{Present = 'yes'}

        Get-NovaDictionaryValue -Dictionary $dictionary -Name 'Present' | Should -Be 'yes'
        Get-NovaDictionaryValue -Dictionary $dictionary -Name 'Absent' | Should -BeNullOrEmpty
    }
}
