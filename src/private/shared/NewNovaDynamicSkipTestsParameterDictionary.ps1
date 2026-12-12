function Get-NovaDynamicParameterAttribute {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.ParameterAttribute])]
    param([string]$ParameterSetName, [switch]$Mandatory)

    $attribute = [System.Management.Automation.ParameterAttribute]::new()
    $attribute.Mandatory = [bool]$Mandatory
    if (-not [string]::IsNullOrEmpty($ParameterSetName)) {
        $attribute.ParameterSetName = $ParameterSetName
    }

    return $attribute
}

function Get-NovaDynamicParameterAttributeCollection {
    [CmdletBinding()]
    [OutputType([System.Collections.ObjectModel.Collection[System.Attribute]])]
    param([string[]]$ParameterSetNameList = @(), [switch]$Mandatory)

    $attributeCollection = [System.Collections.ObjectModel.Collection[System.Attribute]]::new()
    $setNameList = $ParameterSetNameList.Count -eq 0 ? @('') : $ParameterSetNameList
    foreach ($parameterSetName in $setNameList) {
        $attributeCollection.Add((Get-NovaDynamicParameterAttribute -ParameterSetName $parameterSetName -Mandatory:$Mandatory))
    }

    return $attributeCollection
}

function Add-NovaDynamicTypedParameter {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][System.Management.Automation.RuntimeDefinedParameterDictionary]$ParameterDictionary,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][type]$ParameterType,
        [string[]]$ParameterSetNameList = @(),
        [switch]$Mandatory
    )

    $attributeCollection = Get-NovaDynamicParameterAttributeCollection -ParameterSetNameList $ParameterSetNameList -Mandatory:$Mandatory
    $runtimeParameter = [System.Management.Automation.RuntimeDefinedParameter]::new($Name, $ParameterType, $attributeCollection)
    $ParameterDictionary.Add($Name, $runtimeParameter)
}

function Get-NovaDynamicDeliveryParameterDictionary {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.RuntimeDefinedParameterDictionary])]
    param()

    $parameterDictionary = [System.Management.Automation.RuntimeDefinedParameterDictionary]::new()
    Add-NovaDynamicTypedParameter -ParameterDictionary $parameterDictionary -Name 'SkipTests' -ParameterType ([switch])
    Add-NovaDynamicTypedParameter -ParameterDictionary $parameterDictionary -Name 'ContinuousIntegration' -ParameterType ([switch])
    Add-NovaDynamicTypedParameter -ParameterDictionary $parameterDictionary -Name 'OverrideWarning' -ParameterType ([switch])
    return $parameterDictionary
}

function Get-NovaDynamicOverrideWarningParameterDictionary {
    [CmdletBinding()]
    [OutputType([System.Management.Automation.RuntimeDefinedParameterDictionary])]
    param()

    $parameterDictionary = [System.Management.Automation.RuntimeDefinedParameterDictionary]::new()
    Add-NovaDynamicTypedParameter -ParameterDictionary $parameterDictionary -Name 'OverrideWarning' -ParameterType ([switch])
    return $parameterDictionary
}

function Get-NovaDynamicReleaseParameterDictionary {
    [CmdletBinding()]
    param()

    $parameterDictionary = Get-NovaDynamicDeliveryParameterDictionary
    Add-NovaDynamicTypedParameter -ParameterDictionary $parameterDictionary -Name 'Path' -ParameterType ([string]) -ParameterSetNameList @('Local', 'Repository', 'PublishOption')
    # TODO: Remove the legacy PublishOption dynamic parameter this was deprecated on: 2026-05-03.
    Add-NovaDynamicTypedParameter -ParameterDictionary $parameterDictionary -Name 'PublishOption' -ParameterType ([hashtable]) -ParameterSetNameList @('PublishOption') -Mandatory
    return $parameterDictionary
}
