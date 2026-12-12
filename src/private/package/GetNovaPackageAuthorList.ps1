function Get-NovaPackageAuthorList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowNull()]$AuthorValue)

    if ($null -eq $AuthorValue) {
        return @()
    }

    $valueList = $AuthorValue -is [string] ? @($AuthorValue) : $AuthorValue
    if ($valueList -isnot [System.Collections.IEnumerable]) {
        Stop-NovaOperation -Message 'Package.Authors must be a string or an array of strings.' -ErrorId 'Nova.Configuration.PackageAuthorsInvalidType' -Category InvalidData -TargetObject $AuthorValue
    }

    return @($valueList | ForEach-Object {"$( $_ )".Trim()} | Where-Object {-not [string]::IsNullOrWhiteSpace($_)} | Select-Object -Unique)
}
