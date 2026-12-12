function Get-NovaPesterExecution {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Configuration,
        [AllowNull()][object]$ModuleSpecification,
        [string]$ProjectRoot
    )

    $powershell = [powershell]::Create()
    $command = Get-NovaPesterExecutionScript
    $moduleImportSpecification = Get-NovaPropertyValue -InputObject $ModuleSpecification -Name 'FullyQualifiedName'
    $null = $powershell.AddScript($command).AddArgument($Configuration).AddArgument($moduleImportSpecification).AddArgument($ProjectRoot)

    return Build-NovaPesterExecutionState -PowerShell $powershell
}

function Build-NovaPesterExecutionState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][powershell]$PowerShell
    )

    return [pscustomobject]@{
        PowerShell = $PowerShell
        AsyncResult = $PowerShell.BeginInvoke()
        CompletedTestCount = 0
        NextInformationRecordIndex = 0
        TotalTestCount = $null
        LastProgressStatus = $null
        LastProgressPercentComplete = $null
    }
}

function Get-NovaPesterExecutionScript {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $scriptParts = (Get-NovaPesterExecutionImportScript), (Get-NovaPesterExecutionLocationScript), (Get-NovaPesterExecutionSetupScript), (Get-NovaPesterExecutionRunScript)
    return $scriptParts -join "`n"
}

function Get-NovaPesterExecutionLocationScript {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return @'
$enteredProjectRoot = -not [string]::IsNullOrWhiteSpace($ProjectRoot)
if ($enteredProjectRoot) {
    Push-Location -LiteralPath $ProjectRoot
}
'@
}

function Get-NovaPesterExecutionSetupScript {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return @'
$previousProgressPreference = $global:ProgressPreference
$global:ProgressPreference = 'SilentlyContinue'
'@
}

function Get-NovaPesterExecutionImportScript {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return @'
param($Configuration, $ModuleSpecification, $ProjectRoot)
if ($null -ne $ModuleSpecification) {
    Import-Module -FullyQualifiedName $ModuleSpecification -Force -ErrorAction Stop
}
else {
    Import-Module Pester -ErrorAction Stop
}
'@
}

function Get-NovaPesterExecutionRunScript {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return @'
try {
    Invoke-Pester -Configuration $Configuration
} finally {
    $global:ProgressPreference = $previousProgressPreference
    if ($enteredProjectRoot) {
        Pop-Location
    }
}
'@
}
