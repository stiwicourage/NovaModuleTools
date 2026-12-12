function Get-NovaPesterOutputOptionOverride {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PesterConfig, [Parameter(Mandatory)][hashtable]$BoundParameters, [string]$OutputVerbosity, [string]$OutputRenderMode)

    if ($PesterConfig.PSObject.Properties.Name -notcontains 'Output') {
        return $null
    }

    $verbosity = $BoundParameters.ContainsKey('OutputVerbosity') ? $OutputVerbosity : $null
    $renderMode = $BoundParameters.ContainsKey('OutputRenderMode') ? $OutputRenderMode : $null

    return [pscustomobject]@{Verbosity = $verbosity; RenderMode = $renderMode}
}
