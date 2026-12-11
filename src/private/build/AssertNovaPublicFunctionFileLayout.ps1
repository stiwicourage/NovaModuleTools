function Get-NovaPublicFunctionFileList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][pscustomobject]$ProjectInfo
    )

    return @(Get-ChildItem -Path $ProjectInfo.PublicDir -Filter *.ps1 -File -ErrorAction SilentlyContinue)
}

function Get-NovaPublicFunctionFileDisplayPath {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [Parameter(Mandatory)][string]$FullName)

    $hasRoot = $ProjectInfo.PSObject.Properties.Name -contains 'ProjectRoot'
    return $hasRoot ? [System.IO.Path]::GetRelativePath($ProjectInfo.ProjectRoot, $FullName) : $FullName
}

function Get-NovaInvalidPublicFunctionFileList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo)

    $invalidFileList = foreach ($publicFunctionFile in (Get-NovaPublicFunctionFileList -ProjectInfo $ProjectInfo)) {
        $functionNameList = @(Get-FunctionNameFromFile -filePath $publicFunctionFile.FullName)
        if ($functionNameList.Count -ne 1) {
            [pscustomobject]@{
                FilePath = Get-NovaPublicFunctionFileDisplayPath -ProjectInfo $ProjectInfo -FullName $publicFunctionFile.FullName
                FunctionNameList = $functionNameList
            }
        }
    }

    return @($invalidFileList)
}

function Get-NovaPublicFunctionFileValidationLine {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)]$InvalidFile)

    $functionNames = @($InvalidFile.FunctionNameList)
    $functionText = $functionNames.Count -eq 0 ? '<none>' : ($functionNames -join ', ')

    return "- $( $InvalidFile.FilePath ): $functionText"
}

function Format-NovaPublicFunctionFileValidationMessage {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$InvalidFileList)

    $headerLines = @('Files under src/public must contain exactly one top-level function to avoid accidental public API leaks.', '', 'Invalid files:')
    $fileLines = @($InvalidFileList | ForEach-Object {Get-NovaPublicFunctionFileValidationLine -InvalidFile $_})
    $footerLines = @(
        ''
        'Affected commands: Invoke-NovaBuild, nova build, Invoke-NovaTest, nova test, Test-NovaBuild, nova test --build/-b, New-NovaModulePackage, nova package (--skip-tests/-s), Publish-NovaModule, nova publish (--skip-tests), Invoke-NovaRelease, nova release (--skip-tests/-s).'
        'Fix the file layout or continue intentionally with -OverrideWarning / --override-warning / -o.'
    )

    return ($headerLines + $fileLines + $footerLines) -join [Environment]::NewLine
}

function Assert-NovaPublicFunctionFileLayout {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$ProjectInfo, [switch]$OverrideWarningRequested)

    $invalidFileList = @(Get-NovaInvalidPublicFunctionFileList -ProjectInfo $ProjectInfo)
    if ($invalidFileList.Count -eq 0) {
        return
    }

    $message = Format-NovaPublicFunctionFileValidationMessage -InvalidFileList $invalidFileList
    Write-Warning $message

    if ($OverrideWarningRequested) {
        Write-Verbose 'Continuing build because OverrideWarning was specified.'
        return
    }

    Stop-NovaOperation -Message $message -ErrorId 'Nova.Validation.PublicFunctionFileLayoutInvalid' -Category InvalidData -TargetObject $ProjectInfo.PublicDir
}
