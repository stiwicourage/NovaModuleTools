function Initialize-NovaPesterExecutionConfiguration {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PesterConfig, [Parameter(Mandatory)][hashtable]$BoundParameters, [AllowNull()][hashtable]$ExecutionOption)

    Initialize-NovaPesterOutputOption -PesterConfig $PesterConfig -BoundParameters $BoundParameters -ExecutionOption $ExecutionOption

    if ($PesterConfig.TestResult.PSObject.Properties.Name -contains 'Enabled') {
        $PesterConfig.TestResult.Enabled = $false
    }

    $pesterConfigurationOverride = Get-NovaPesterOverrideValue -InputObject $ExecutionOption -Name 'PesterConfigurationOverride'
    if ($null -ne $pesterConfigurationOverride) {
        Initialize-NovaPesterContainerOverride -PesterConfig $PesterConfig -PesterConfigurationOverride $pesterConfigurationOverride -ProjectRoot (Get-NovaPesterOverrideValue -InputObject $ExecutionOption -Name 'ProjectRoot')
    }
}

function Initialize-NovaPesterOutputOption {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PesterConfig, [Parameter(Mandatory)][hashtable]$BoundParameters, [AllowNull()][hashtable]$ExecutionOption)

    $override = Get-NovaPesterOutputOptionOverride -PesterConfig $PesterConfig -BoundParameters $BoundParameters -OutputVerbosity (Get-NovaPesterOverrideValue -InputObject $ExecutionOption -Name 'OutputVerbosity') -OutputRenderMode (Get-NovaPesterOverrideValue -InputObject $ExecutionOption -Name 'OutputRenderMode')
    if ($null -eq $override) {
        return
    }

    if ($null -ne $override.Verbosity) {
        $PesterConfig.Output.Verbosity = $override.Verbosity
    }

    if ($null -ne $override.RenderMode) {
        $PesterConfig.Output.RenderMode = $override.RenderMode
    }
}

function Initialize-NovaPesterContainerOverride {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$PesterConfig, [Parameter(Mandatory)][object]$PesterConfigurationOverride, [string]$ProjectRoot)

    $overridePropertyNames = @(Get-NovaPesterOverridePropertyName -InputObject $PesterConfigurationOverride)
    if ($overridePropertyNames.Count -eq 0) {
        return
    }

    $containerOverride = @(Get-NovaPesterOverrideContainer -PesterConfigurationOverride $PesterConfigurationOverride -PropertyName $overridePropertyNames)
    $resolvedRunPath = @(Get-NovaResolvedPesterOverridePathSet -Path (Get-NovaPesterOverridePathInput -Path $PesterConfig.Run.Path) -ProjectRoot $ProjectRoot)
    $providedContainerByPath = Get-NovaPesterProvidedContainerByPath -Container $containerOverride -ResolvedRunPath $resolvedRunPath -ProjectRoot $ProjectRoot
    $PesterConfig.Run.Container = @($resolvedRunPath | ForEach-Object {Resolve-NovaPesterContainerSelection -Path $_ -ProvidedContainerByPath $providedContainerByPath})
    $PesterConfig.Run.Path = @()
}

function Get-NovaPesterOverrideContainer {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([Parameter(Mandatory)][object]$PesterConfigurationOverride, [AllowEmptyCollection()][string[]]$PropertyName)

    Assert-NovaAllowedPesterConfigurationOverridePath -PropertyName $PropertyName -AllowedPropertyName 'Run' -Prefix ''
    $runOverride = Get-NovaPesterOverrideValue -InputObject $PesterConfigurationOverride -Name 'Run'
    Assert-NovaAllowedPesterConfigurationOverridePath -PropertyName @(Get-NovaPesterOverridePropertyName -InputObject $runOverride) -AllowedPropertyName 'Container' -Prefix 'Run'

    $container = Get-NovaPesterOverrideValue -InputObject $runOverride -Name 'Container'
    $containerList = $null -eq $container ? @() : @($container)
    if ($containerList.Count -eq 0) {
        Stop-NovaOperation -Message "Invoke-NovaTest only supports PesterConfigurationOverride.Run.Container in v1. Provide one or more file-backed containers created with New-PesterContainer -Path." -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject 'PesterConfigurationOverride.Run.Container'
    }

    return $containerList
}

function Get-NovaPesterProvidedContainerByPath {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][object[]]$Container, [AllowEmptyCollection()][string[]]$ResolvedRunPath, [string]$ProjectRoot)

    $containerByPath = @{}
    foreach ($item in $Container) {
        $path = Get-NovaValidatedPesterOverrideContainerPath -Container $item -ResolvedRunPath $ResolvedRunPath -ProjectRoot $ProjectRoot
        if ($containerByPath.ContainsKey($path)) {
            Stop-NovaOperation -Message "PesterConfigurationOverride.Run.Container cannot contain multiple containers for the same test path: $path" -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject $path
        }

        $containerByPath[$path] = $item
    }

    return $containerByPath
}

function Resolve-NovaPesterContainerSelection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][hashtable]$ProvidedContainerByPath
    )

    if ($ProvidedContainerByPath.ContainsKey($Path)) {
        return $ProvidedContainerByPath[$Path]
    }

    return New-PesterContainer -Path $Path
}

function Assert-NovaAllowedPesterConfigurationOverridePath {
    [CmdletBinding()]
    param(
        [AllowEmptyCollection()][string[]]$PropertyName,
        [Parameter(Mandatory)][string]$AllowedPropertyName,
        [Parameter(Mandatory)][AllowEmptyString()][string]$Prefix
    )

    foreach ($name in @($PropertyName | Where-Object {-not [string]::IsNullOrWhiteSpace([string]$_)})) {
        if ($name -eq $AllowedPropertyName) {
            continue
        }

        $path = @($Prefix, $name | Where-Object {-not [string]::IsNullOrWhiteSpace([string]$_)}) -join '.'
        Stop-NovaOperation -Message "Invoke-NovaTest only supports PesterConfigurationOverride.Run.Container in v1. Unsupported override path: $path" -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject $path
    }
}

function Get-NovaValidatedPesterOverrideContainerPath {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Container, [Parameter(Mandatory)][string[]]$ResolvedRunPath, [string]$ProjectRoot)

    Assert-NovaPesterOverrideFileContainer -Container $Container
    $resolvedContainerPath = Resolve-NovaPesterOverridePath -Path ([string](Get-NovaPesterOverrideValue -InputObject $Container -Name 'Item')) -ProjectRoot $ProjectRoot
    if ($ResolvedRunPath -notcontains $resolvedContainerPath) {
        Stop-NovaOperation -Message "Invoke-NovaTest only accepts PesterConfigurationOverride.Run.Container entries for unit-test files discovered by Nova. Unsupported container path: $resolvedContainerPath" -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject $resolvedContainerPath
    }

    return $resolvedContainerPath
}

function Assert-NovaPesterOverrideFileContainer {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object]$Container)

    if ([string](Get-NovaPesterOverrideValue -InputObject $Container -Name 'Type') -ne 'File') {
        Stop-NovaOperation -Message "Invoke-NovaTest only supports file-backed PesterConfigurationOverride.Run.Container entries created with New-PesterContainer -Path. ScriptBlock and other container types are not supported." -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject $Container
    }

    if ([string]::IsNullOrWhiteSpace([string](Get-NovaPesterOverrideValue -InputObject $Container -Name 'Item'))) {
        Stop-NovaOperation -Message 'PesterConfigurationOverride.Run.Container entries must expose a file path in the Item property.' -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject $Container
    }
}

function Get-NovaResolvedPesterOverridePathSet {
    [CmdletBinding()]
    [OutputType([object[]])]
    param([AllowEmptyCollection()][string[]]$Path, [string]$ProjectRoot)

    $resolvedPath = @($Path | Where-Object {-not [string]::IsNullOrWhiteSpace([string]$_)} | ForEach-Object {Resolve-NovaPesterOverridePath -Path $_ -ProjectRoot $ProjectRoot})

    return @($resolvedPath | Select-Object -Unique | Sort-Object)
}

function Get-NovaPesterOverridePathInput {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [AllowNull()][object]$Path
    )

    $pathValue = Get-NovaPesterOverrideValue -InputObject $Path -Name 'Value'
    if ($null -ne $pathValue) {
        return @($pathValue)
    }

    return @($Path)
}

function Resolve-NovaPesterOverridePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$ProjectRoot
    )

    $candidatePath = $Path
    if (-not [System.IO.Path]::IsPathRooted($candidatePath) -and -not [string]::IsNullOrWhiteSpace($ProjectRoot)) {
        $candidatePath = Join-Path $ProjectRoot $candidatePath
    }

    if (-not (Test-Path -LiteralPath $candidatePath -PathType Leaf)) {
        Stop-NovaOperation -Message "PesterConfigurationOverride.Run.Container path does not exist: $candidatePath" -ErrorId 'Nova.Validation.UnsupportedPesterConfigurationOverride' -Category InvalidArgument -TargetObject $candidatePath
    }

    return (Resolve-Path -LiteralPath $candidatePath -ErrorAction Stop).Path
}

function Get-NovaPesterOverridePropertyName {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [AllowNull()][object]$InputObject
    )

    if ($null -eq $InputObject) {
        return @()
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        return @($InputObject.Keys)
    }

    return @($InputObject.PSObject.Properties.Name)
}

function Get-NovaPesterOverrideValue {
    [CmdletBinding()]
    param([AllowNull()][object]$InputObject, [Parameter(Mandatory)][string]$Name)

    if ($null -eq $InputObject) {
        return $null
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        return $InputObject.Contains($Name) ? $InputObject[$Name] : $null
    }

    return $InputObject.PSObject.Properties.Name -contains $Name ? $InputObject.$Name : $null
}
