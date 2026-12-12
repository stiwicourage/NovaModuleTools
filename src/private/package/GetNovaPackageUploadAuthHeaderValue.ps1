function Resolve-NovaPackageUploadAuthScheme {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()]$AuthSettings, [string]$AuthenticationScheme)

    $scheme = [string]::IsNullOrWhiteSpace($AuthenticationScheme) ? (Get-NovaPackageSettingValue -InputObject $AuthSettings -Name 'Scheme') : $AuthenticationScheme
    return [string]::IsNullOrWhiteSpace("$scheme") ? 'Bearer' : "$scheme".Trim()
}

function Get-NovaPackageUploadAuthHeaderValue {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()]$AuthSettings, [string]$AuthenticationScheme, [Parameter(Mandatory)][string]$HeaderName, [Parameter(Mandatory)][string]$Token)

    if (-not $HeaderName.Equals('Authorization', [System.StringComparison]::OrdinalIgnoreCase)) {
        return $Token
    }

    $scheme = Resolve-NovaPackageUploadAuthScheme -AuthSettings $AuthSettings -AuthenticationScheme $AuthenticationScheme
    return $scheme.Equals('None', [System.StringComparison]::OrdinalIgnoreCase) ? $Token : "$scheme $Token"
}
