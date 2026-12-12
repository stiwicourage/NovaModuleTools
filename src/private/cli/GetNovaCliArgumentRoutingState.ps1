function Merge-NovaCliParameterSet {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)][hashtable]$BaseParameters,
        [Parameter(Mandatory)][hashtable]$AdditionalParameters
    )

    foreach ($parameterName in $AdditionalParameters.Keys) {
        $BaseParameters[$parameterName] = $AdditionalParameters[$parameterName]
    }

    return $BaseParameters
}

function Get-NovaCliNormalizedRootCommand {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Command)

    $rootAlias = @{'-h' = '--help'; '-v' = '--version'}

    return $rootAlias.ContainsKey($Command) ? $rootAlias[$Command] : $Command
}

function Test-NovaCliMutatingCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Command
    )

    return @('build', 'test', 'package', 'deploy', 'bump', 'update', 'notification', 'publish', 'release') -contains $Command
}

function Test-NovaCliConfirmSupportedCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Command
    )

    return Test-NovaCliMutatingCommand -Command $Command
}

function Get-NovaCliLegacyOptionReplacement {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Option)

    $replacementMap = (Get-NovaCliLegacyLocationOptionMap) + (Get-NovaCliLegacyValueOptionMap) + (Get-NovaCliLegacyModeOptionMap) + (Get-NovaCliLegacyFlagOptionMap)

    return $replacementMap[$Option.ToLowerInvariant()]
}

function Get-NovaCliLegacyLocationOptionMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return @{
        '-moduledirectorypath' = "'--path' or '-p'"
        '-packagepath' = "'--path' or '-p'"
        '-path' = "'--path' or '-p'"
        '-repository' = "'--repository' or '-r'"
        '-uploadpath' = "'--upload-path' or '-o'"
        '-url' = "'--url' or '-u'"
    }
}

function Get-NovaCliLegacyValueOptionMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return @{
        '-apikey' = "'--api-key' or '-k'"
        '-authenticationscheme' = "'--auth-scheme' or '-a'"
        '-header' = "'--header' or '-H'"
        '-packagetype' = "'--type' or '-t'"
        '-token' = "'--token' or '-k'"
        '-tokenenvironmentvariable' = "'--token-env' or '-e'"
        '-type' = "'--type' or '-t'"
    }
}

function Get-NovaCliLegacyModeOptionMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return @{
        '-build' = "'--build' or '-b'"
        '-confirm' = "'--confirm' or '-c'"
        '-continuousintegration' = "'--continuous-integration' or '-i'"
        '-disable' = "'--disable' or '-d'"
        '-enable' = "'--enable' or '-e'"
        '-example' = "'--example' or '-e'"
    }
}

function Get-NovaCliLegacyFlagOptionMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return @{
        '-installed' = "'--installed' or '-i'"
        '-local' = "'--local' or '-l'"
        '-overridewarning' = "'--override-warning' or '-o'"
        '-preview' = "'--preview' or '-p'"
        '-skiptests' = "'--skip-tests' or '-s'"
        '-verbose' = "'--verbose' or '-v'"
        '-whatif' = "'--what-if' or '-w'"
    }
}

function Test-NovaCliLegacySingleHyphenOption {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Argument
    )

    return $Argument -match '^-[^-].+$'
}

function Assert-NovaCliArgumentSyntax {
    [CmdletBinding()]
    param([AllowEmptyCollection()][string[]]$Arguments = @())

    foreach ($argument in $Arguments) {
        $message = Get-NovaCliArgumentSyntaxError -Argument $argument
        if ($null -ne $message) {
            Stop-NovaOperation -Message $message -ErrorId 'Nova.Validation.UnsupportedCliOptionSyntax' -Category InvalidArgument -TargetObject $argument
        }
    }
}

function Get-NovaCliArgumentSyntaxError {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Argument)

    if ($Argument.ToLowerInvariant() -eq '--whatif') {
        return "Unsupported CLI option syntax: $Argument. Use '--what-if' or '-w' instead."
    }

    if (-not (Test-NovaCliLegacySingleHyphenOption -Argument $Argument)) {
        return $null
    }

    $replacement = Get-NovaCliLegacyOptionReplacement -Option $Argument
    $guidance = [string]::IsNullOrWhiteSpace($replacement) ? "Use long options with '--' or single-character short options." : "Use $replacement instead."

    return "Unsupported CLI option syntax: $Argument. $guidance"
}

function Add-NovaCliCommonOption {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$Argument, [Parameter(Mandatory)][hashtable]$ForwardedParameters)

    $parameterName = @{'--verbose' = 'Verbose'; '-v' = 'Verbose'; '--what-if' = 'WhatIf'; '-w' = 'WhatIf'}[$Argument]
    if ($null -ne $parameterName) {
        $ForwardedParameters[$parameterName] = $true
    }

    return $Argument -in '--confirm', '-c', '--verbose', '-v', '--what-if', '-w'
}

function Test-NovaCliWhatIfOption {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Argument)

    return $Argument -in '--what-if', '-w'
}

function Test-NovaCliConfirmOption {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Argument
    )

    return $Argument -match '^(--confirm|-c)$'
}

function Assert-NovaCliConfirmSupportedCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Command,
        [Parameter(Mandatory)][string]$Argument
    )

    if (-not (Test-NovaCliConfirmOption -Argument $Argument)) {
        return
    }

    if (Test-NovaCliConfirmSupportedCommand -Command $Command) {
        return
    }

    Stop-NovaOperation -Message "The 'nova $Command' CLI command does not support '--confirm'/'-c'." -ErrorId 'Nova.Validation.UnsupportedCliConfirm' -Category InvalidOperation -TargetObject 'Confirm'
}

function Get-NovaCliArgumentRoutingState {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Command, [AllowNull()][string[]]$Arguments)

    $normalizedCommand = Get-NovaCliNormalizedRootCommand -Command $Command
    $state = [pscustomobject]@{Command = $normalizedCommand; Arguments = [System.Collections.Generic.List[string]]::new(); ForwardedParameters = @{}; WhatIfEnabled = $false; CliConfirmEnabled = $false}

    foreach ($argument in $Arguments) {
        Assert-NovaCliConfirmSupportedCommand -Command $normalizedCommand -Argument $argument
        Add-NovaCliArgumentToRoutingState -State $state -Argument $argument
    }

    $state.Arguments = @($state.Arguments)

    return $state
}

function Add-NovaCliArgumentToRoutingState {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$State, [Parameter(Mandatory)][string]$Argument)

    if ((Test-NovaCliMutatingCommand -Command $State.Command) -and (Add-NovaCliCommonOption -Argument $Argument -ForwardedParameters $State.ForwardedParameters)) {
        Register-NovaCliOptionFlag -State $State -Argument $Argument
        return
    }

    if (($State.Command -eq 'init') -and (Test-NovaCliWhatIfOption -Argument $Argument)) {
        $State.WhatIfEnabled = $true
        return
    }

    $State.Arguments.Add($Argument)
}

function Register-NovaCliOptionFlag {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$State, [Parameter(Mandatory)][string]$Argument)

    if (Test-NovaCliWhatIfOption -Argument $Argument) {
        $State.WhatIfEnabled = $true
    }

    if (Test-NovaCliConfirmOption -Argument $Argument) {
        $State.CliConfirmEnabled = $true
    }
}
