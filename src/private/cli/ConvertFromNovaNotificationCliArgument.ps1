function ConvertFrom-NovaNotificationCliArgument {
    [CmdletBinding()]
    param([string[]]$Arguments)

    return Get-NovaCliModeArgumentValue -Arguments $Arguments -Definition (Get-NovaNotificationCliModeDefinition)
}

function Get-NovaNotificationCliModeDefinition {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $message = "Unsupported 'nova notification' usage. Use 'nova notification', 'nova notification --enable'/'nova notification -e', or 'nova notification --disable'/'nova notification -d'."
    return [pscustomobject]@{
        EmptyResult = 'status'
        TokenMap = @{'--enable' = 'enable'; '-e' = 'enable'; '--disable' = 'disable'; '-d' = 'disable'}
        Usage = [pscustomobject]@{Message = $message; ErrorId = 'Nova.Validation.UnsupportedNotificationCliUsage'}
        UnknownArgumentUsesUsageError = $false
    }
}
