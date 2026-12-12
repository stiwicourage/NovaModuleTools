function Get-NovaTestWorkflowProfile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$TestOption
    )

    $testMode = Get-NovaTestWorkflowMode -TestOption $TestOption
    $modeProfile = $testMode -eq 'BuildValidation' ? (Get-NovaBuildValidationWorkflowProfile) : (Get-NovaUnitWorkflowProfile)

    return $modeProfile | Add-Member -NotePropertyName Mode -NotePropertyValue $testMode -PassThru
}

function Get-NovaBuildValidationWorkflowProfile {
    [CmdletBinding()]
    param()

    return [pscustomobject]@{
        BuildRequested = $true
        CommandName = 'Test-NovaBuild'
        CoverageEnabled = $false
        IncludePattern = '*.Integration.Tests.ps1'
        ExcludePattern = @()
        TestResultFileName = 'TestResults.xml'
    }
}

function Get-NovaUnitWorkflowProfile {
    [CmdletBinding()]
    param()

    return [pscustomobject]@{
        BuildRequested = $false
        CommandName = 'Invoke-NovaTest'
        CoverageEnabled = $true
        IncludePattern = '*.Tests.ps1'
        ExcludePattern = @('*.Integration.Tests.ps1')
        TestResultFileName = 'UnitTestResults.xml'
    }
}

function Get-NovaTestWorkflowMode {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][hashtable]$TestOption
    )

    $requestedMode = Get-NovaTestOptionValue -TestOption $TestOption -Name TestMode
    if ([string]::IsNullOrWhiteSpace([string]$requestedMode)) {
        return 'Unit'
    }

    return [string]$requestedMode
}
