function New-NovaPackageUploadOption {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only normalizes bound parameters into an options object and does not mutate state.')]
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$BoundParameters)

    $scalarNameList = 'Url', 'Repository', 'UploadPath', 'Headers', 'Token', 'TokenEnvironmentVariable', 'AuthenticationScheme'
    $option = [ordered]@{PackagePath = @($BoundParameters['PackagePath']); PackageType = @($BoundParameters['PackageType'])}
    $scalarNameList | ForEach-Object {$option[$_] = $BoundParameters[$_]}
    return [pscustomobject]$option
}
