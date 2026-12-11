function Get-NovaPublishWorkflowContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][hashtable]$PublishOption,
        [hashtable]$WorkflowParams = @{},
        [Parameter(Mandatory)][hashtable]$WorkflowSettings
    )

    $request = [ordered]@{ProjectInfo = $ProjectInfo; WorkflowParams = $WorkflowParams} + (Get-NovaPublishWorkflowRequestFieldMap -PublishOption $PublishOption -WorkflowSettings $WorkflowSettings)
    $publishInvocation = Resolve-NovaPublishInvocationFromOption -ProjectInfo $ProjectInfo -PublishOption $PublishOption
    $invocationFields = Get-NovaPublishWorkflowInvocationFieldMap -PublishInvocation $publishInvocation -Request $request
    $actionFields = Get-NovaPublishWorkflowActionFieldMap -PublishInvocation $publishInvocation -Request $request -WorkflowSettings $WorkflowSettings

    return [pscustomobject]($request + $invocationFields + $actionFields)
}

function Get-NovaPublishWorkflowRequestFieldMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][hashtable]$PublishOption,
        [Parameter(Mandatory)][hashtable]$WorkflowSettings
    )

    return [ordered]@{
        WorkflowName = $WorkflowSettings.WorkflowName
        LocalRequested = [bool]($PublishOption.ContainsKey('Local') -and $PublishOption.Local)
        SkipTestsRequested = [bool](Get-NovaPublishOptionValue -PublishOption $PublishOption -Name SkipTests)
        ContinuousIntegrationRequested = [bool](Get-NovaPublishOptionValue -PublishOption $PublishOption -Name ContinuousIntegration)
        OverrideWarningRequested = [bool](Get-NovaPublishOptionValue -PublishOption $PublishOption -Name OverrideWarning)
    }
}

function Resolve-NovaPublishInvocationFromOption {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][hashtable]$PublishOption
    )

    $repository = Get-NovaPublishOptionValue -PublishOption $PublishOption -Name Repository
    $moduleDirectoryPath = Get-NovaPublishOptionValue -PublishOption $PublishOption -Name ModuleDirectoryPath
    $apiKey = Get-NovaPublishOptionValue -PublishOption $PublishOption -Name ApiKey
    return Resolve-NovaPublishInvocation -ProjectInfo $ProjectInfo -Repository $repository -ModuleDirectoryPath $moduleDirectoryPath -ApiKey $apiKey
}

function Get-NovaPublishWorkflowInvocationFieldMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][pscustomobject]$PublishInvocation,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Request
    )

    return [ordered]@{
        PublishInvocation = $PublishInvocation
        PublishParams = Get-NovaResolvedPublishParameterMap -PublishInvocation $PublishInvocation -WorkflowParams $Request.WorkflowParams
        Target = $PublishInvocation.Target
    }
}

function Get-NovaPublishWorkflowActionFieldMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)][pscustomobject]$PublishInvocation,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Request,
        [Parameter(Mandatory)][hashtable]$WorkflowSettings
    )

    return [ordered]@{
        LocalPublishActivation = if (Test-NovaWorkflowSettingEnabled -WorkflowSettings $WorkflowSettings -Name IncludeLocalPublishActivation) {Get-NovaLocalPublishActivation -PublishInvocation $PublishInvocation}
        Operation = Get-NovaPublishWorkflowOperation -IsLocal:$PublishInvocation.IsLocal -Release:(Test-NovaWorkflowSettingEnabled -WorkflowSettings $WorkflowSettings -Name Release) -SkipTestsRequested:$Request.SkipTestsRequested
    }
}

function Test-NovaWorkflowSettingEnabled {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][hashtable]$WorkflowSettings,
        [Parameter(Mandatory)][string]$Name
    )

    return [bool]($WorkflowSettings.ContainsKey($Name) -and $WorkflowSettings[$Name])
}
