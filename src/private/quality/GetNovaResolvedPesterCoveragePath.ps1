function Get-NovaResolvedPesterCoveragePath {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    $coveragePath = @(Get-NovaConfiguredPesterCoveragePath -ProjectPesterSettings $ProjectInfo.Pester)
    if ($coveragePath.Count -eq 0) {
        return @()
    }

    $coverageFile = @(Get-NovaPesterCoverageFile -ProjectRoot $ProjectInfo.ProjectRoot)
    $resolvedPath = New-Object 'System.Collections.Generic.List[string]'
    $coveragePath | ForEach-Object {Add-NovaResolvedCoveragePath -ResolvedPath $resolvedPath -CoverageFile $coverageFile -Pattern $_}

    return @($resolvedPath)
}

function Get-NovaConfiguredPesterCoveragePath {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][object]$ProjectPesterSettings
    )

    $codeCoverageSettings = Get-NovaEnabledPesterCodeCoverageSetting -ProjectPesterSettings $ProjectPesterSettings

    return @(
        Get-NovaPesterSettingValue -InputObject $codeCoverageSettings -Name 'Path' |
            Where-Object {-not [string]::IsNullOrWhiteSpace([string]$_)}
    )
}

function Get-NovaPesterCoverageFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ProjectRoot
    )

    $resolvedProjectRoot = [System.IO.Path]::GetFullPath($ProjectRoot)
    foreach ($file in (Get-ChildItem -LiteralPath $resolvedProjectRoot -Recurse -File | Sort-Object FullName)) {
        [pscustomobject]@{
            NativePath = $file.FullName
            FullPath = ConvertTo-NovaCoveragePathString -Path $file.FullName
            RelativePath = ConvertTo-NovaCoveragePathString -Path ([System.IO.Path]::GetRelativePath($resolvedProjectRoot, $file.FullName))
        }
    }
}

function Add-NovaResolvedCoveragePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[string]]$ResolvedPath,
        [Parameter(Mandatory)][object[]]$CoverageFile,
        [Parameter(Mandatory)][string]$Pattern
    )

    $patternVariant = @(Get-NovaCoveragePathPatternVariant -Pattern $Pattern)

    foreach ($file in $CoverageFile) {
        if ((Test-NovaCoveragePathMatch -CoverageFile $file -Pattern $patternVariant) -and -not $ResolvedPath.Contains($file.NativePath)) {
            $ResolvedPath.Add($file.NativePath)
        }
    }
}

function Test-NovaCoveragePathMatch {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][pscustomobject]$CoverageFile,
        [Parameter(Mandatory)][string[]]$Pattern
    )

    foreach ($item in $Pattern) {
        $wildcardPattern = [System.Management.Automation.WildcardPattern]::new($item, [System.Management.Automation.WildcardOptions]::IgnoreCase)
        if ($wildcardPattern.IsMatch($CoverageFile.RelativePath) -or $wildcardPattern.IsMatch($CoverageFile.FullPath)) {
            return $true
        }
    }

    return $false
}

function Get-NovaCoveragePathPatternVariant {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][string]$Pattern
    )

    $collapsedPattern = ConvertTo-NovaCoveragePathString -Path $Pattern
    $patternVariant = @($collapsedPattern)
    while ($collapsedPattern.Contains('/**/')) {
        $collapsedPattern = $collapsedPattern.Replace('/**/', '/')
        $patternVariant += $collapsedPattern
    }

    return $patternVariant
}

function ConvertTo-NovaCoveragePathString {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path
    )

    return $Path -replace '\\', '/'
}
