BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/GetNovaPesterHeartbeatInterval.ps1')
}

Describe 'Get-NovaPesterHeartbeatInterval' {
    It 'returns the configured heartbeat milliseconds' {
        Get-NovaPesterHeartbeatInterval -ProgressContext ([pscustomobject]@{HeartbeatMilliseconds = 500}) | Should -Be 500
    }

    It 'defaults to 2000 milliseconds when no heartbeat is configured' {
        Get-NovaPesterHeartbeatInterval -ProgressContext ([pscustomobject]@{}) | Should -Be 2000
    }
}
