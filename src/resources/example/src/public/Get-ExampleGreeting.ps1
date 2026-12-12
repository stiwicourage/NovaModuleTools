function Get-ExampleGreeting {
    [CmdletBinding()]
    param([string]$Name, [switch]$AsObject)

    $configuration = Get-ExampleConfiguration
    $audience = $Name
    if ([string]::IsNullOrWhiteSpace($Name)) {
        $audience = $configuration.DefaultAudience
    }
    $message = '{0}, {1}!' -f $configuration.GreetingPrefix, $audience

    if (-not $AsObject) {
        return $message
    }

    return [pscustomobject]@{Message = $message; Audience = $audience; ConfigurationPath = $configuration.ConfigurationPath}
}
