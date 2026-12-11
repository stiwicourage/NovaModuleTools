function Get-NovaResolvedPublishParameterMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][pscustomobject]$PublishInvocation,
        [hashtable]$WorkflowParams = @{}
    )

    $publishParams = $PublishInvocation.Parameters.Clone()
    foreach ($parameterName in $WorkflowParams.Keys) {
        $publishParams[$parameterName] = $WorkflowParams[$parameterName]
    }

    return $publishParams
}
