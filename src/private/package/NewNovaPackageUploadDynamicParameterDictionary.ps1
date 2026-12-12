function New-NovaPackageUploadRuntimeParameter {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only returns runtime parameter metadata and does not mutate state.')]
    [CmdletBinding()]
    [OutputType([System.Management.Automation.RuntimeDefinedParameter])]
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][type]$Type)

    $attributeCollection = [System.Collections.ObjectModel.Collection[System.Attribute]]::new()
    $attributeCollection.Add([System.Management.Automation.ParameterAttribute]::new())
    return [System.Management.Automation.RuntimeDefinedParameter]::new($Name, $Type, $attributeCollection)
}

function New-NovaPackageUploadDynamicParameterDictionary {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only returns runtime parameter metadata and does not mutate state.')]
    [CmdletBinding()]
    [OutputType([System.Management.Automation.RuntimeDefinedParameterDictionary])]
    param()

    $dictionary = [System.Management.Automation.RuntimeDefinedParameterDictionary]::new()
    $typeMap = [ordered]@{UploadPath = [string]; Headers = [hashtable]; Token = [string]; TokenEnvironmentVariable = [string]; AuthenticationScheme = [string]}
    $typeMap.Keys | ForEach-Object {$dictionary.Add($_, (New-NovaPackageUploadRuntimeParameter -Name $_ -Type $typeMap[$_]))}

    return $dictionary
}
