function Get-OrderedScriptFileForDirectory {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][string]$Directory, [Parameter(Mandatory)][string]$ProjectRoot, [Parameter(Mandatory)][bool]$Recurse)

    if (-not (Test-Path -LiteralPath $Directory)) {
        return @()
    }

    $items = Get-ChildItem -Path $Directory -Filter '*.ps1' -File -Recurse:$Recurse -ErrorAction SilentlyContinue
    $root = $ProjectRoot
    $sortKeyList = @(
        @{Expression = {(Get-NormalizedRelativePath -Root $root -FullName $_.FullName).ToLowerInvariant()}}
        @{Expression = {$_.FullName.ToLowerInvariant()}}
    )

    return @($items | Sort-Object -Stable -Property $sortKeyList)
}
