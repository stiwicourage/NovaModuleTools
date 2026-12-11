function Get-NovaModuleAgenticCopilotProjectShortName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Answer
    )

    if (-not $Answer.ContainsKey('ProjectShortName') -or [string]::IsNullOrWhiteSpace($Answer.ProjectShortName)) {
        Stop-NovaOperation -Message 'Project short name is required when Agentic Copilot setup is enabled.' -ErrorId 'Nova.Validation.AgenticCopilotProjectShortNameMissing' -Category InvalidData -TargetObject 'ProjectShortName'
    }

    return $Answer.ProjectShortName
}

function Get-NovaModuleAgenticCopilotProjectDescription {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][hashtable]$Answer)

    if ([string]::IsNullOrWhiteSpace($Answer.Description)) {
        return "$( $Answer.ProjectName ) is a PowerShell module project scaffolded with NovaModuleTools."
    }

    return $Answer.Description.TrimEnd('. ') + '.'
}

function Get-NovaModuleAgenticCopilotDefaultStartHereBody {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return @'
Use this repository as the starting point for your module.

- Review `README.md`, `CONTRIBUTING.md`, and `.github/copilot-instructions.md`.
- Use `Invoke-NovaBuild` / `% nova build` to produce the first local build.
- Use `Invoke-NovaTest` / `% nova test` for unit tests and `Test-NovaBuild` / `% nova test --build` for build-validation integration tests before opening a pull request.
'@
}

function Get-NovaModuleAgenticCopilotTemplateTokenMap {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][hashtable]$Answer)

    return [ordered]@{
        '{{ProjectName}}' = $Answer.ProjectName
        '{{ShortName}}' = Get-NovaModuleAgenticCopilotProjectShortName -Answer $Answer
        '{{ProjectDescription}}' = Get-NovaModuleAgenticCopilotProjectDescription -Answer $Answer
        '{{StartHereBody}}' = Get-NovaModuleAgenticCopilotDefaultStartHereBody
    }
}

function Get-NovaModuleAgenticCopilotExampleIntroduction {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    return @'
The packaged example scaffold keeps its working sample source, tests, and package configuration so you can inspect and adapt a real Nova project layout.

'@
}

function Get-NovaModuleAgenticCopilotExampleStartHereBody {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$ProjectRoot)

    $existingReadmePath = Join-Path $ProjectRoot 'README.md'
    $existingReadmeContent = (Test-Path -LiteralPath $existingReadmePath) ? (Get-Content -LiteralPath $existingReadmePath -Raw) : ''
    $headingIndex = $existingReadmeContent.IndexOf("`n## ")
    if ($headingIndex -lt 0) {
        return $null
    }

    return (Get-NovaModuleAgenticCopilotExampleIntroduction) + $existingReadmeContent.Substring($headingIndex + 1).TrimStart()
}

function Get-NovaModuleAgenticCopilotTokenMapWithStartHere {
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)][hashtable]$TokenMap, [Parameter(Mandatory)][string]$StartHereBody)

    $mergedTokenMap = [ordered]@{}
    foreach ($entry in $TokenMap.GetEnumerator()) {
        $mergedTokenMap[$entry.Key] = $entry.Value
    }

    $mergedTokenMap['{{StartHereBody}}'] = $StartHereBody
    return $mergedTokenMap
}

function Get-NovaModuleAgenticCopilotReadmeContent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$TemplateContent,
        [Parameter(Mandatory)][hashtable]$TokenMap,
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$Example
    )

    $startHereBody = $Example ? (Get-NovaModuleAgenticCopilotExampleStartHereBody -ProjectRoot $ProjectRoot) : $null
    $effectiveTokenMap = $startHereBody ? (Get-NovaModuleAgenticCopilotTokenMapWithStartHere -TokenMap $TokenMap -StartHereBody $startHereBody) : $TokenMap
    return Expand-NovaModuleAgenticCopilotTemplateContent -Content $TemplateContent -TokenMap $effectiveTokenMap
}

function Expand-NovaModuleAgenticCopilotTemplateContent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Content,
        [Parameter(Mandatory)][System.Collections.IDictionary]$TokenMap
    )

    $expandedContent = $Content
    foreach ($entry in $TokenMap.GetEnumerator()) {
        $expandedContent = $expandedContent.Replace([string]$entry.Key, [string]$entry.Value)
    }

    return $expandedContent
}

function Test-NovaModuleAgenticCopilotTemplateFileEnabled {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][hashtable]$Answer, [Parameter(Mandatory)][string]$RelativePath, [switch]$Example)

    $isTestFile = $RelativePath.StartsWith('tests/', [System.StringComparison]::OrdinalIgnoreCase)
    $pesterEnabled = $Answer.ContainsKey('EnablePester') -and $Answer.EnablePester -eq 'Yes'
    return (-not $isTestFile) -or [bool]$Example -or $pesterEnabled
}

function Test-NovaModuleAgenticCopilotPathMatchesPolicyEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RelativePath,
        [Parameter(Mandatory)][string]$Entry
    )

    if ( $Entry.EndsWith('/', [System.StringComparison]::Ordinal)) {
        return $RelativePath.StartsWith($Entry, [System.StringComparison]::OrdinalIgnoreCase)
    }

    return $RelativePath.Equals($Entry, [System.StringComparison]::OrdinalIgnoreCase)
}

function Test-NovaModuleAgenticCopilotPathMatchesPolicyList {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$RelativePath,
        [string[]]$EntryList = @()
    )

    foreach ($entry in @($EntryList)) {
        if (Test-NovaModuleAgenticCopilotPathMatchesPolicyEntry -RelativePath $RelativePath -Entry $entry) {
            return $true
        }
    }

    return $false
}

function Get-NovaModuleAgenticCopilotDestinationWriteMode {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$RelativePath, [AllowNull()][pscustomobject]$ScaffoldPolicy)

    if ($null -eq $ScaffoldPolicy) {
        return 'Overwrite'
    }

    $modeByPolicyList = [ordered]@{ManagedOverwritePathList = 'Overwrite'; AddOnlyPathList = 'AddIfMissing'}
    $matchedList = $modeByPolicyList.Keys | Where-Object {Test-NovaModuleAgenticCopilotPathMatchesPolicyList -RelativePath $RelativePath -EntryList $ScaffoldPolicy.$_} | Select-Object -First 1
    return $matchedList ? $modeByPolicyList[$matchedList] : 'Skip'
}

function Test-NovaModuleAgenticCopilotShouldWriteDestinationFile {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$DestinationPath,
        [Parameter(Mandatory)][string]$WriteMode
    )

    if ($WriteMode -eq 'Overwrite') {
        return $true
    }

    if ($WriteMode -eq 'AddIfMissing') {
        return -not (Test-Path -LiteralPath $DestinationPath)
    }

    return $false
}

function ConvertTo-NovaModuleAgenticCopilotNormalizedFileContent {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowEmptyString()][string]$Content)

    $trimmedContent = [string]::IsNullOrEmpty($Content) ? '' : $Content.TrimEnd([char[]]@([char]13, [char]10))
    if ($trimmedContent.Length -eq 0) {
        return $Content
    }

    return $trimmedContent + ($Content.Contains("`r`n") ? "`r`n" : "`n")
}

function Get-NovaModuleAgenticCopilotDestinationContent {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$RelativePath,
        [Parameter(Mandatory)][string]$TemplateContent,
        [Parameter(Mandatory)][System.Collections.IDictionary]$ScaffoldContext
    )

    if ($RelativePath -eq 'README.md') {
        return Get-NovaModuleAgenticCopilotReadmeContent -TemplateContent $TemplateContent -TokenMap $ScaffoldContext['TokenMap'] -ProjectRoot $ScaffoldContext['ProjectRoot'] -Example:([bool]$ScaffoldContext['Example'])
    }

    return Expand-NovaModuleAgenticCopilotTemplateContent -Content $TemplateContent -TokenMap $ScaffoldContext['TokenMap']
}

function Write-NovaModuleAgenticCopilotDestinationFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$DestinationPath,
        [Parameter(Mandatory)][string]$Content
    )

    $destinationDirectory = Split-Path -Parent $DestinationPath
    if (-not (Test-Path -LiteralPath $destinationDirectory)) {
        New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
    }

    $normalizedContent = ConvertTo-NovaModuleAgenticCopilotNormalizedFileContent -Content $Content
    Set-Content -LiteralPath $DestinationPath -Value $normalizedContent -Encoding utf8 -NoNewline
}

function Get-NovaModuleAgenticCopilotTemplateTarget {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.IO.FileInfo]$TemplateFile, [Parameter(Mandatory)][hashtable]$Context)

    $relativePath = Get-NormalizedRelativePath -Root $Context.TemplateRoot -FullName $TemplateFile.FullName
    if (-not (Test-NovaModuleAgenticCopilotTemplateFileEnabled -Answer $Context.Answer -RelativePath $relativePath -Example:$Context.Example)) {
        return $null
    }

    $destinationPath = Join-Path $Context.ProjectRoot ($relativePath -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $writeMode = Get-NovaModuleAgenticCopilotDestinationWriteMode -RelativePath $relativePath -ScaffoldPolicy $Context.ScaffoldPolicy
    if (Test-NovaModuleAgenticCopilotShouldWriteDestinationFile -DestinationPath $destinationPath -WriteMode $writeMode) {
        return [pscustomobject]@{RelativePath = $relativePath; DestinationPath = $destinationPath}
    }

    return $null
}

function Write-NovaModuleAgenticCopilotTemplateFile {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.IO.FileInfo]$TemplateFile, [Parameter(Mandatory)][hashtable]$Context)

    $target = Get-NovaModuleAgenticCopilotTemplateTarget -TemplateFile $TemplateFile -Context $Context
    if ($null -eq $target) {
        return
    }

    $templateContent = Get-Content -LiteralPath $TemplateFile.FullName -Raw
    $destinationContent = Get-NovaModuleAgenticCopilotDestinationContent -RelativePath $target.RelativePath -TemplateContent $templateContent -ScaffoldContext $Context
    Write-NovaModuleAgenticCopilotDestinationFile -DestinationPath $target.DestinationPath -Content $destinationContent
}

function Get-NovaModuleAgenticCopilotScaffoldContext {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][hashtable]$Answer, [Parameter(Mandatory)][string]$ProjectRoot, [bool]$Example, [AllowNull()][pscustomobject]$ScaffoldPolicy)

    return @{
        TemplateRoot = Get-NovaModuleAgenticCopilotTemplateRoot
        Answer = $Answer
        TokenMap = Get-NovaModuleAgenticCopilotTemplateTokenMap -Answer $Answer
        ProjectRoot = $ProjectRoot
        Example = $Example
        ScaffoldPolicy = $ScaffoldPolicy
    }
}

function Initialize-NovaModuleAgenticCopilotScaffold {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Answer,
        [Parameter(Mandatory)][string]$ProjectRoot,
        [switch]$Example,
        [AllowNull()][pscustomobject]$ScaffoldPolicy = $null
    )

    $context = Get-NovaModuleAgenticCopilotScaffoldContext -Answer $Answer -ProjectRoot $ProjectRoot -Example ([bool]$Example) -ScaffoldPolicy $ScaffoldPolicy
    Get-ChildItem -LiteralPath $context.TemplateRoot -File -Recurse -Force | Sort-Object FullName | ForEach-Object {
        Write-NovaModuleAgenticCopilotTemplateFile -TemplateFile $_ -Context $context
    }
}
