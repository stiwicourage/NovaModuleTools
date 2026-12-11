function Get-NovaGitIgnoreManagedLineList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return @(
        '# CI/local test artifacts'
        'testResults.xml'
        'coverage.xml'
        'artifacts/'
        'dist/'
        'run.ps1'
        'reload.ps1'
    )
}

function Get-NovaGitIgnoreLineList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowEmptyString()][string]$Content)

    if ( [string]::IsNullOrEmpty($Content)) {
        return @()
    }

    $lineList = [regex]::Split($Content, '\r?\n')
    $lastIndex = $lineList.Count - 1
    while ($lastIndex -ge 0 -and $lineList[$lastIndex] -eq '') {
        $lastIndex--
    }

    return @($lineList | Select-Object -First ($lastIndex + 1))
}

function ConvertTo-NovaGitIgnoreContent {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowEmptyCollection()][string[]]$LineList = @()
    )

    if (@($LineList).Count -eq 0) {
        return ''
    }

    return (@($LineList) -join [Environment]::NewLine) + [Environment]::NewLine
}

function Get-NovaGitIgnoreLineListToAppend {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][string[]]$ExistingLineList)

    $managedLineList = Get-NovaGitIgnoreManagedLineList
    $commentLine = $managedLineList[0]
    $missingArtifactLineList = @($managedLineList | Select-Object -Skip 1 | Where-Object {$ExistingLineList -notcontains $_})
    $commentLineList = ($missingArtifactLineList.Count -eq 0 -or $ExistingLineList -contains $commentLine) ? @() : @($commentLine)
    return @($commentLineList + $missingArtifactLineList)
}

function Get-NovaGitIgnoreUpdatedContent {
    [CmdletBinding()]
    param([AllowEmptyString()][string]$ExistingContent)

    $existingLineList = @(Get-NovaGitIgnoreLineList -Content $ExistingContent)
    $lineListToAppend = @(Get-NovaGitIgnoreLineListToAppend -ExistingLineList $existingLineList)
    if ($lineListToAppend.Count -eq 0) {
        return $null
    }

    $separatorList = $existingLineList.Count -gt 0 ? @('') : @()
    return ConvertTo-NovaGitIgnoreContent -LineList ($existingLineList + $separatorList + $lineListToAppend)
}

function Get-NovaGitIgnoreChangePlan {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][string]$GitIgnorePath)

    if (-not (Test-Path -LiteralPath $GitIgnorePath -PathType Leaf)) {
        return @{Action = 'Create default .gitignore'; Content = ConvertTo-NovaGitIgnoreContent -LineList (Get-NovaGitIgnoreManagedLineList)}
    }

    $updatedContent = Get-NovaGitIgnoreUpdatedContent -ExistingContent (Get-Content -LiteralPath $GitIgnorePath -Raw)
    return ($null -eq $updatedContent) ? $null : @{Action = 'Append missing default .gitignore entries'; Content = $updatedContent}
}

function Update-NovaGitIgnore {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    $gitIgnorePath = Join-Path $ProjectRoot '.gitignore'
    $plan = Get-NovaGitIgnoreChangePlan -GitIgnorePath $gitIgnorePath
    if ($null -eq $plan -or -not $PSCmdlet.ShouldProcess($gitIgnorePath, $plan.Action)) {
        return
    }

    Set-Content -LiteralPath $gitIgnorePath -Value $plan.Content -Encoding utf8 -NoNewline
}
