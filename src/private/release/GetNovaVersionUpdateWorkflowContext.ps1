function Get-NovaVersionUpdateWorkflowContext {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$PreviewRelease,
        [switch]$ContinuousIntegrationRequested,
        [switch]$OverrideWarningRequested
    )

    $commitMessages = @(Get-GitCommitMessageForVersionBump -ProjectRoot $ProjectRoot)
    Assert-NovaVersionBumpInferenceAvailability -ProjectRoot $ProjectRoot -CommitMessages $commitMessages -OverrideWarningRequested:$OverrideWarningRequested
    $contextInput = @{ProjectRoot = $ProjectRoot; ProjectInfo = (Get-NovaProjectInfo -Path $ProjectRoot); CommitMessages = $commitMessages}
    $contextInput.Label = Get-NovaVersionLabelForBump -ProjectRoot $ProjectRoot -CommitMessages $commitMessages -ContinuousIntegrationRequested:$ContinuousIntegrationRequested
    Add-NovaVersionUpdatePlanToContextInput -ContextInput $contextInput -PreviewRelease:$PreviewRelease

    return Get-NovaVersionUpdateWorkflowContextObject -ContextInput $contextInput -PreviewRelease:$PreviewRelease -ContinuousIntegrationRequested:$ContinuousIntegrationRequested
}

function Add-NovaVersionUpdatePlanToContextInput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$ContextInput,
        [switch]$PreviewRelease
    )

    $labelResolution = Get-NovaVersionUpdateLabelResolution -ProjectInfo $ContextInput.ProjectInfo -Label $ContextInput.Label -PreviewRelease:$PreviewRelease
    $ContextInput.EffectiveLabel = $labelResolution.EffectiveLabel
    $ContextInput.AdvisoryMessage = $labelResolution.AdvisoryMessage
    $ContextInput.VersionUpdatePlan = Get-NovaVersionUpdatePlan -ProjectInfo $ContextInput.ProjectInfo -Label $labelResolution.EffectiveLabel -PreviewRelease:$PreviewRelease
}

function Assert-NovaVersionBumpInferenceAvailability {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot,
        [AllowEmptyCollection()][string[]]$CommitMessages = @(),
        [switch]$OverrideWarningRequested
    )

    if ($CommitMessages.Count -gt 0 -or (Test-GitRepositoryIsAvailable -ProjectRoot $ProjectRoot)) {
        return
    }

    $message = Get-NovaVersionBumpInferenceUnavailableMessage
    Write-Warning $message
    Resolve-NovaVersionBumpInferenceUnavailable -Message $message -ProjectRoot $ProjectRoot -OverrideWarningRequested:$OverrideWarningRequested
}

function Resolve-NovaVersionBumpInferenceUnavailable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Message,
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$OverrideWarningRequested
    )

    if ($OverrideWarningRequested) {
        Write-Verbose 'Continuing version bump because OverrideWarning was specified and Git-based bump inference is unavailable.'
        return
    }

    Stop-NovaOperation -Message $Message -ErrorId 'Nova.Workflow.VersionBumpInferenceUnavailable' -Category InvalidOperation -TargetObject $ProjectRoot
}

function Get-NovaVersionBumpInferenceUnavailableMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return 'Cannot infer the version bump label from Git history because no Git repository was found for this project path. Use -OverrideWarning / --override-warning / -o to continue intentionally with a Patch fallback, for example in example or template flows.'
}

function Get-NovaVersionUpdateLabelResolution {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo,
        [Parameter(Mandatory)][string]$Label,
        [switch]$PreviewRelease
    )

    $currentVersion = Get-NovaCurrentVersionForUpdatePlan -ProjectInfo $ProjectInfo
    $effectiveLabel = Get-NovaVersionUpdateEffectiveLabelForResolution -CurrentVersion $currentVersion -Label $Label -PreviewRelease:$PreviewRelease
    $hasAdvisory = Test-NovaVersionUpdateUsesInitialDevelopmentAdvisory -CurrentVersion $currentVersion -PreviewRelease:$PreviewRelease

    return [pscustomobject]@{
        EffectiveLabel = $effectiveLabel
        AdvisoryMessage = if ($hasAdvisory) {Get-NovaInitialDevelopmentVersioningMessage}
    }
}

function Get-NovaVersionUpdateEffectiveLabelForResolution {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [Parameter(Mandatory)][string]$Label,
        [switch]$PreviewRelease
    )

    $useMinor = Test-NovaVersionUpdateUsesMajorZeroFallback -CurrentVersion $CurrentVersion -Label $Label -PreviewRelease:$PreviewRelease
    if ($useMinor) {return 'Minor'}
    $usePatch = Test-NovaVersionUpdateUsesPreviewPatchFallback -CurrentVersion $CurrentVersion -PreviewRelease:$PreviewRelease
    if ($usePatch) {return 'Patch'}

    return $Label
}

function Test-NovaVersionUpdateUsesPreviewPatchFallback {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [switch]$PreviewRelease
    )

    if (-not $PreviewRelease) {
        return $false
    }

    return [string]::IsNullOrWhiteSpace($CurrentVersion.PreReleaseLabel)
}

function Test-NovaVersionUpdateUsesInitialDevelopmentAdvisory {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [switch]$PreviewRelease
    )

    if ($PreviewRelease) {
        return $false
    }

    return $CurrentVersion.Major -eq 0
}

function Test-NovaVersionUpdateUsesMajorZeroFallback {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][semver]$CurrentVersion,
        [Parameter(Mandatory)][string]$Label,
        [switch]$PreviewRelease
    )

    if ($PreviewRelease -or $Label -ne 'Major') {
        return $false
    }

    return $CurrentVersion.Major -eq 0
}

function Get-NovaInitialDevelopmentVersioningMessage {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return 'Major version zero (0.y.z) is for initial development, so Nova keeps stable bumps on the 0.y.z line and plans breaking-change bumps as the next minor version instead of 1.0.0. Set 1.0.0 manually once the software is stable; after that, automatic major-version bumps work normally.'
}

function Get-NovaVersionUpdateWorkflowContextObject {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$ContextInput,
        [switch]$PreviewRelease,
        [switch]$ContinuousIntegrationRequested
    )

    $context = Get-NovaVersionUpdateWorkflowContextIdentity -ContextInput $ContextInput
    $context.PreviewRelease = [bool]$PreviewRelease
    $context.ContinuousIntegrationRequested = [bool]$ContinuousIntegrationRequested

    return [pscustomobject]$context
}

function Get-NovaVersionUpdateWorkflowContextIdentity {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][hashtable]$ContextInput)

    $context = Get-NovaVersionUpdateWorkflowContextSource -ContextInput $ContextInput
    $projectInfo = $ContextInput.ProjectInfo
    $context.Target = [System.IO.Path]::GetFileName($projectInfo.ProjectJSON)
    $context.Action = "Update module version using $($ContextInput.Label) release label"
    $context.PreviousVersion = $projectInfo.Version
    $context.NewVersion = $ContextInput.VersionUpdatePlan.NewVersion.ToString()

    return $context
}

function Get-NovaVersionUpdateWorkflowContextSource {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][hashtable]$ContextInput)

    $commitMessages = @($ContextInput.CommitMessages)
    $context = [ordered]@{CommitMessages = $commitMessages; CommitCount = $commitMessages.Count}
    foreach ($name in 'ProjectRoot', 'ProjectInfo', 'Label', 'EffectiveLabel', 'AdvisoryMessage') {
        $context[$name] = $ContextInput[$name]
    }

    return $context
}
