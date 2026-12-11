function New-InitiateGitRepo {
    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)][string]$DirectoryPath,
        [switch]$PassThru
    )

    if (-not (Test-NovaGitInitializationPossible -DirectoryPath $DirectoryPath) -or -not $PSCmdlet.ShouldProcess($DirectoryPath, "Initiating git on $DirectoryPath")) {
        return
    }

    Invoke-NovaGitInitialization -DirectoryPath $DirectoryPath
    if ($PassThru) {
        return $true
    }
}

function Test-NovaGitInitializationPossible {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$DirectoryPath)

    if (-not (Test-NovaGitCommandAvailable)) {
        Write-Warning 'Git is not installed. Please install Git and initialize repo manually'
        return $false
    }

    if (Test-Path -LiteralPath (Join-Path $DirectoryPath '.git')) {
        Write-Warning 'A Git repository already exists in this directory.'
        return $false
    }

    return $true
}

function Invoke-NovaGitInitialization {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$DirectoryPath
    )

    $result = Get-NovaGitInitializationResult -DirectoryPath $DirectoryPath
    if ($result.ExitCode -ne 0) {
        Stop-NovaOperation -Message (Get-NovaGitInitializationFailureMessage -Result $result) -ErrorId 'Nova.Dependency.GitRepositoryInitializationFailed' -Category OpenError -TargetObject $DirectoryPath
    }

    Write-Verbose 'Git repository initialized successfully'
}

function Get-NovaGitInitializationResult {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$DirectoryPath
    )

    try {
        return Invoke-NovaGitCommand -ProjectRoot $DirectoryPath -Arguments @('init')
    } catch {
        Stop-NovaOperation -Message "Failed to initialize Git repo: $( $_.Exception.Message )" -ErrorId 'Nova.Dependency.GitRepositoryInitializationFailed' -Category OpenError -TargetObject $DirectoryPath
    }
}

function Get-NovaGitInitializationFailureMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][pscustomobject]$Result
    )

    $details = Get-NovaGitCommandOutputText -Result $Result
    if ( [string]::IsNullOrWhiteSpace($details)) {
        return 'Failed to initialize Git repo.'
    }

    return "Failed to initialize Git repo: $details"
}
