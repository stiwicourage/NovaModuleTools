function Get-NovaProjectResourceCandidate {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][string]$FileName)

    try {
        $projectInfo = Get-NovaProjectInfo -Path (Get-Location).Path
        return [string]::IsNullOrWhiteSpace($projectInfo.ResourcesDir) ? @() : @([System.IO.Path]::GetFullPath((Join-Path $projectInfo.ResourcesDir $FileName)))
    } catch {
        Write-Verbose "Project resource discovery unavailable, falling back to module-relative resources: $( $_.Exception.Message )"
        return @()
    }
}

function Get-ResourceFilePath {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$FileName)

    $moduleCandidates = @("resources/$FileName", "../resources/$FileName") | ForEach-Object {[System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot $_))}
    $candidates = @(@(Get-NovaProjectResourceCandidate -FileName $FileName) + $moduleCandidates | Select-Object -Unique)
    $existingCandidate = $candidates | Where-Object {Test-Path -LiteralPath $_} | Select-Object -First 1
    if ($existingCandidate) {
        return $existingCandidate
    }

    Stop-NovaOperation -Message "Resource file not found: $FileName. Checked: $( $candidates -join ', ' )" -ErrorId 'Nova.Environment.ResourceFileNotFound' -Category ObjectNotFound -TargetObject $FileName
}
