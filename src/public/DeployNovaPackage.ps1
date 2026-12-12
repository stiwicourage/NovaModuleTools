function Deploy-NovaPackage {
    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([object[]])]
    param([string[]]$PackagePath, [string[]]$PackageType, [string]$Url, [string]$Repository)

    dynamicparam {
        return New-NovaPackageUploadDynamicParameterDictionary
    }

    end {
        $workflowContext = Get-NovaPackageDeployCommandContext -BoundParameters $PSBoundParameters
        if (-not $PSCmdlet.ShouldProcess($workflowContext.Target, $workflowContext.Operation)) { return @() }

        return Invoke-NovaPackageDeployUpload -WorkflowContext $workflowContext
    }
}
