function Test-NovaBuild {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param ([string[]]$TagFilter, [string[]]$ExcludeTagFilter, [ValidateSet('None', 'Normal', 'Detailed', 'Diagnostic')][string]$OutputVerbosity, [ValidateSet('Auto', 'Ansi')][string]$OutputRenderMode)

    dynamicparam {
        return Get-NovaDynamicOverrideWarningParameterDictionary
    }

    end {
        $workflowContext = Get-NovaTestWorkflowContext -TestOption (Get-NovaPublicTestOption -TestMode 'BuildValidation' -BoundParameters $PSBoundParameters) -BoundParameters $PSBoundParameters
        $shouldRun = $PSCmdlet.ShouldProcess($workflowContext.Target, $workflowContext.Operation)
        if (-not $shouldRun -and -not $WhatIfPreference) { return }

        Invoke-NovaTestWorkflow -WorkflowContext $workflowContext -ShouldRun:$shouldRun
    }
}
