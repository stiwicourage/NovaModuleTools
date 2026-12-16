function Test-NovaContinuousIntegrationEnvironment
{
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    $value = Get-NovaEnvironmentVariableValue -Name 'CI'
    if ( [string]::IsNullOrWhiteSpace($value))
    {
        return $false
    }

    return $value.Trim() -notin @('false', '0')
}
