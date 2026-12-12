function Get-NovaVersionLabelForBump {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [string[]]$CommitMessages = @(),
        [switch]$ContinuousIntegrationRequested
    )

    if ($CommitMessages.Count -gt 0) {
        return Get-VersionLabelFromCommitSet -Messages $CommitMessages
    }

    Assert-NovaVersionBumpCommitsAvailable -ProjectRoot $ProjectRoot -ContinuousIntegrationRequested:$ContinuousIntegrationRequested
    return 'Patch'
}

function Assert-NovaVersionBumpCommitsAvailable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$ContinuousIntegrationRequested
    )

    if (-not (Test-GitRepositoryIsAvailable -ProjectRoot $ProjectRoot)) {
        return
    }

    Assert-NovaGitRepositoryHasCommittedHead -ProjectRoot $ProjectRoot
    Assert-NovaGitRepositoryHasCommitsSinceLatestTag -ProjectRoot $ProjectRoot -ContinuousIntegrationRequested:$ContinuousIntegrationRequested
}

function Assert-NovaGitRepositoryHasCommittedHead {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    if (-not (Test-GitRepositoryHasCommittedHead -ProjectRoot $ProjectRoot)) {
        Stop-NovaOperation -Message 'Cannot bump version because the repository has no commits yet. Create an initial commit first.' -ErrorId 'Nova.Workflow.GitRepositoryHasNoCommits' -Category InvalidOperation -TargetObject $ProjectRoot
    }
}

function Assert-NovaGitRepositoryHasCommitsSinceLatestTag {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$ContinuousIntegrationRequested
    )

    if ((Test-GitRepositoryHasCommitsSinceLatestTag -ProjectRoot $ProjectRoot) -or $ContinuousIntegrationRequested) {
        return
    }

    Stop-NovaOperation -Message 'Cannot bump version because there are no commits since the latest tag.' -ErrorId 'Nova.Workflow.NoCommitsSinceLatestTag' -Category InvalidOperation -TargetObject $ProjectRoot
}

function Test-GitRepositoryIsAvailable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    return Test-NovaGitCommandSucceeded -ProjectRoot $ProjectRoot -Arguments @('rev-parse', '--git-dir')
}

function Test-GitRepositoryHasCommittedHead {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    return Test-NovaGitCommandSucceeded -ProjectRoot $ProjectRoot -Arguments @('rev-parse', '--verify', 'HEAD')
}

function Test-NovaGitCommandSucceeded {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [Parameter(Mandatory)][string[]]$Arguments
    )

    $result = Invoke-NovaGitCommand -ProjectRoot $ProjectRoot -Arguments $Arguments
    return $result.ExitCode -eq 0
}

function Test-GitRepositoryHasCommitsSinceLatestTag {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    $lastTagResult = Get-NovaLatestVersionTagResult -ProjectRoot $ProjectRoot
    $lastTag = Get-NovaGitCommandOutputText -Result $lastTagResult
    if ($lastTagResult.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($lastTag)) {
        return $true
    }

    $commitCountResult = Invoke-NovaGitCommand -ProjectRoot $ProjectRoot -Arguments @('rev-list', '--count', "$lastTag..HEAD")
    $commitCount = Get-NovaGitCommandOutputText -Result $commitCountResult
    return $commitCountResult.ExitCode -ne 0 -or $commitCount -ne '0'
}
