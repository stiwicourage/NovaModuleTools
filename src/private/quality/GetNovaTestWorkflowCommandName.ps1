function Get-NovaTestWorkflowCommandName {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$WorkflowContext
    )

    $commandName = Get-NovaPropertyValue -InputObject $WorkflowContext -Name 'CommandName'
    if ([string]::IsNullOrWhiteSpace([string]$commandName)) {
        return 'Invoke-NovaTest'
    }

    return [string]$commandName
}
