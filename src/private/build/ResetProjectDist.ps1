function Reset-ProjectDist {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param ([pscustomobject]$ProjectInfo)

    $data = Get-NovaBuildProjectInfo -ProjectInfo $ProjectInfo
    try {
        Write-Verbose 'Running dist folder reset'
        if (Test-Path $data.OutputDir) {
            Remove-Item -Path $data.OutputDir -Recurse -Force -ProgressAction SilentlyContinue -ErrorAction Stop
        }

        Initialize-ProjectDistFolder -Path $data.OutputDir, $data.OutputModuleDir
    } catch {
        Stop-NovaOperation -Message "Failed to reset Dist folder: $( $_.Exception.Message )" -ErrorId 'Nova.Dependency.DistResetFailed' -Category OpenError -TargetObject $data.OutputDir
    }
}

function Initialize-ProjectDistFolder {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string[]]$Path)

    foreach ($directory in $Path) {
        New-Item -Path $directory -ItemType Directory -Force -ErrorAction Stop | Out-Null
    }
}
