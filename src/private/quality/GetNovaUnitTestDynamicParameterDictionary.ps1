function Get-NovaUnitTestDynamicParameterDictionary {
    [OutputType([System.Management.Automation.RuntimeDefinedParameterDictionary])]
    param()

    $dictionary = Get-NovaDynamicOverrideWarningParameterDictionary
    $attributeCollection = [System.Collections.ObjectModel.Collection[System.Attribute]]::new()
    $attributeCollection.Add([System.Management.Automation.ParameterAttribute]::new())
    $dictionary.Add('PesterConfigurationOverride', [System.Management.Automation.RuntimeDefinedParameter]::new('PesterConfigurationOverride', [hashtable], $attributeCollection))
    return $dictionary
}
