function Write-NovaUpdateLookupUnavailableWarning
{
    [CmdletBinding()]
    param()

    $message = @(
        'NovaModuleTools cannot check for updates because PSModuleUpdate is not installed.'
        'Run the update command to make sure the newest NovaModuleTools is installed; it installs PSModuleUpdate when needed:'
        'PS> Update-NovaModuleTool'
        '% nova update'
    ) -join [Environment]::NewLine

    Write-Warning $message
}
