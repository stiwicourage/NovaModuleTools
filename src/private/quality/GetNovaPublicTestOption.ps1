function Get-NovaPublicTestOption {
    [OutputType([hashtable])]
    param([string]$TestMode, [System.Collections.IDictionary]$BoundParameters)

    $option = @{
        TestMode = $TestMode
        TagFilter = $BoundParameters['TagFilter']
        ExcludeTagFilter = $BoundParameters['ExcludeTagFilter']
        OutputVerbosity = $BoundParameters['OutputVerbosity']
        OutputRenderMode = $BoundParameters['OutputRenderMode']
    }

    if ($TestMode -eq 'Unit') {
        $option.PesterConfigurationOverride = $BoundParameters['PesterConfigurationOverride'] -as [hashtable]
    }

    return $option
}
