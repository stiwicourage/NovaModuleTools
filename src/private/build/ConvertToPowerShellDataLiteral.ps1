function ConvertTo-PowerShellDataLiteral {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()]$Value, [int]$IndentLevel = 0)

    if ($Value -is [System.Collections.IDictionary] -or (Test-PowerShellDataList -Value $Value)) {
        return ConvertTo-PowerShellCollectionLiteral -Value $Value -IndentLevel $IndentLevel
    }

    return ConvertTo-PowerShellScalarLiteral -Value $Value
}

function ConvertTo-PowerShellScalarLiteral {
    [CmdletBinding()]
    [OutputType([string])]
    param([AllowNull()]$Value)

    if ($null -eq $Value) {
        return '$null'
    }

    if ($Value -is [bool]) {
        return $Value ? '$true' : '$false'
    }

    if (Test-PowerShellDataNumber -Value $Value) {
        return [System.Management.Automation.LanguagePrimitives]::ConvertTo($Value, [string], [System.Globalization.CultureInfo]::InvariantCulture)
    }

    return ConvertTo-PowerShellQuotedStringLiteral -Value ([string]$Value)
}

function ConvertTo-PowerShellQuotedStringLiteral {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowEmptyString()]
        [Parameter(Mandatory)][string]$Value
    )

    return "'$( $Value -replace '''', '''''' )'"
}

function Test-PowerShellDataNumber {
    [CmdletBinding()]
    [OutputType([bool])]
    param([AllowNull()]$Value)

    $numberTypeList = 'Byte', 'SByte', 'Int16', 'UInt16', 'Int32', 'UInt32', 'Int64', 'UInt64', 'Decimal', 'Double', 'Single'

    return $Value -is [ValueType] -and "System.$( $Value.GetType().Name )" -eq $Value.GetType().FullName -and $numberTypeList -contains $Value.GetType().Name
}

function Test-PowerShellDataList {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [AllowNull()]$Value
    )

    return $Value -is [System.Collections.IList] -and $Value -isnot [string]
}

function ConvertTo-PowerShellCollectionLiteral {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Value, [int]$IndentLevel = 0)

    $blockMetadata = Get-PowerShellCollectionBlockDescriptor -Value $Value
    if ($null -ne $blockMetadata.EmptyLiteral) {
        return $blockMetadata.EmptyLiteral
    }

    $itemList = Get-PowerShellCollectionBlockItemList -Value $Value -IndentLevel $IndentLevel

    return Format-PowerShellDataBlock -OpeningToken $blockMetadata.OpeningToken -ItemList $itemList -IndentLevel $IndentLevel -ClosingToken $blockMetadata.ClosingToken
}

function Get-PowerShellDataIndent {
    [CmdletBinding()]
    param(
        [int]$IndentLevel = 0
    )

    return (' ' * 4 * $IndentLevel)
}

function Format-PowerShellDataBlock {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][string]$OpeningToken,
        [Parameter(Mandatory)][string[]]$ItemList,
        [int]$IndentLevel = 0,
        [string]$ClosingToken = '}'
    )

    $joinedItems = $ItemList -join "`n"
    $closingIndent = Get-PowerShellDataIndent -IndentLevel $IndentLevel
    return "$OpeningToken`n$joinedItems`n$closingIndent$ClosingToken"
}

function Get-PowerShellCollectionBlockDescriptor {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Value
    )

    if ($Value -is [System.Collections.IDictionary]) {
        return Get-PowerShellCollectionBlockDescriptorForCount -Count $Value.Count -EmptyLiteral '@{}' -OpeningToken '@{' -ClosingToken '}'
    }

    if ($Value -is [System.Collections.IList]) {
        return Get-PowerShellCollectionBlockDescriptorForCount -Count $Value.Count -EmptyLiteral '@()' -OpeningToken '@(' -ClosingToken ')'
    }

    throw "Unsupported PowerShell data collection type: $($Value.GetType().FullName)"
}

function Get-PowerShellCollectionBlockDescriptorForCount {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][int]$Count,
        [Parameter(Mandatory)][string]$EmptyLiteral,
        [Parameter(Mandatory)][string]$OpeningToken,
        [Parameter(Mandatory)][string]$ClosingToken
    )

    $isEmpty = $Count -eq 0

    return [pscustomobject]@{
        EmptyLiteral = $isEmpty ? $EmptyLiteral : $null
        OpeningToken = $isEmpty ? $null : $OpeningToken
        ClosingToken = $isEmpty ? $null : $ClosingToken
    }
}

function Get-PowerShellCollectionBlockItemList {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)]$Value, [int]$IndentLevel = 0)

    $childIndent = Get-PowerShellDataIndent -IndentLevel ($IndentLevel + 1)
    if ($Value -is [System.Collections.IDictionary]) {
        return Get-PowerShellDictionaryBlockItemList -Value $Value -ChildIndent $childIndent -IndentLevel $IndentLevel
    }

    foreach ($item in $Value) {
        "$childIndent$( ConvertTo-PowerShellDataLiteral -Value $item -IndentLevel ($IndentLevel + 1) )"
    }
}

function Get-PowerShellDictionaryBlockItemList {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)]$Value, [Parameter(Mandatory)][string]$ChildIndent, [int]$IndentLevel = 0)

    foreach ($key in (Get-PowerShellDataDictionaryKeyList -Dictionary $Value)) {
        $keyLiteral = ConvertTo-PowerShellQuotedStringLiteral -Value $key
        "$ChildIndent$keyLiteral = $( ConvertTo-PowerShellDataLiteral -Value $Value[$key] -IndentLevel ($IndentLevel + 1) )"
    }
}

function Get-PowerShellDataDictionaryKeyList {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$Dictionary
    )

    $keyList = @($Dictionary.Keys | ForEach-Object {[string]$_})
    if ($Dictionary -is [System.Collections.Specialized.OrderedDictionary] -or
        $Dictionary.GetType().FullName -eq 'System.Management.Automation.OrderedHashtable') {
        return $keyList
    }

    return @($keyList | Sort-Object)
}
