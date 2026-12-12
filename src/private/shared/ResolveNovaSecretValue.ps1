function Get-NovaSecretSourceValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$SecretSources,
        [Parameter(Mandatory)][string]$Name
    )

    if ($SecretSources.PSObject.Properties.Name -contains $Name) {
        return $SecretSources.$Name
    }

    return $null
}

function Get-NovaSecretEnvironmentVariableName {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$SecretSources)

    $nameList = 'ExplicitEnvironmentVariableName', 'ConfiguredEnvironmentVariableName', 'DefaultEnvironmentVariableName'
    return Get-NovaFirstConfiguredValue -CandidateList @($nameList | ForEach-Object {Get-NovaSecretSourceValue -SecretSources $SecretSources -Name $_})
}

function Resolve-NovaSecretValue {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$SecretSources)

    $explicitValue = Get-NovaSecretSourceValue -SecretSources $SecretSources -Name 'ExplicitValue'
    if (Test-NovaConfiguredValue -Value $explicitValue) {
        return $explicitValue
    }

    $environmentVariableName = Get-NovaSecretEnvironmentVariableName -SecretSources $SecretSources
    if (Test-NovaConfiguredValue -Value $environmentVariableName) {
        return Get-NovaEnvironmentVariableValue -Name $environmentVariableName
    }

    return Get-NovaFirstConfiguredValue -CandidateList @((Get-NovaSecretSourceValue -SecretSources $SecretSources -Name 'ConfiguredValue'))
}
