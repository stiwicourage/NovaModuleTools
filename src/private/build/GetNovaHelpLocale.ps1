function Get-NovaHelpLocale {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][System.IO.FileInfo[]]$HelpMarkdownFiles)

    $locales = foreach ($file in $HelpMarkdownFiles) {
        Get-NovaHelpMarkdownLocale -Path $file.FullName
    }

    $distinctLocales = @($locales | Where-Object {-not [string]::IsNullOrWhiteSpace($_)} | Select-Object -Unique)
    if ($distinctLocales.Count -gt 1) {
        Stop-NovaOperation -Message "Multiple help locales found in docs metadata: $( $distinctLocales -join ', ' )" -ErrorId 'Nova.Configuration.HelpLocaleConflict' -Category InvalidData -TargetObject $distinctLocales
    }

    return $distinctLocales.Count -eq 1 ? $distinctLocales[0] : 'en-US'
}

function Get-NovaHelpMarkdownLocale {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Path)

    $localeLine = Get-Content -LiteralPath $Path -TotalCount 20 | Where-Object {$_ -match '^Locale:\s*(.+)$'} | Select-Object -First 1
    if (-not [string]::IsNullOrWhiteSpace($localeLine)) {
        return $localeLine -replace '^Locale:\s*', ''
    }
}
