function Confirm-NovaCliRoutedCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext, [Parameter(Mandatory)][string]$Command)

    $isConfirmationNeeded = $InvocationContext.CliConfirmEnabled -and -not $InvocationContext.WhatIfEnabled
    if ($isConfirmationNeeded -and (Test-NovaCliMutatingCommand -Command $Command)) {
        Confirm-NovaCliCommandAction -Command $Command
    }
}

function Invoke-NovaCliParsedCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][pscustomobject]$InvocationContext,
        [Parameter(Mandatory)][string]$ParserCommand,
        [Parameter(Mandatory)][string]$ActionCommand
    )

    $arguments = $InvocationContext.Arguments
    $mutatingCommonParameters = $InvocationContext.MutatingCommonParameters
    $options = & $ParserCommand -Arguments $arguments
    return & $ActionCommand @options @mutatingCommonParameters
}

function Invoke-NovaCliTestRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $options = ConvertFrom-NovaTestCliArgument -Arguments $InvocationContext.Arguments
    $actionCommand = if ($options.ContainsKey('Build') -and [bool]$options.Build) {
        'Test-NovaBuild'
    } else {
        'Invoke-NovaTest'
    }

    $mutatingCommonParameters = $InvocationContext.MutatingCommonParameters
    $options.Remove('Build') | Out-Null
    return & $actionCommand @options @mutatingCommonParameters
}

function Invoke-NovaCliBumpCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $commandOutput = @(Invoke-NovaCliParsedCommand -InvocationContext $InvocationContext -ParserCommand 'ConvertFrom-NovaBumpCliArgument' -ActionCommand 'Update-NovaModuleVersion' 3>&1)
    $capturedOutput = Read-NovaCliCapturedOutput -OutputRecords $commandOutput
    Write-NovaCliCapturedWarning -WarningMessages $capturedOutput.WarningMessages
    return $capturedOutput.Result
}

function Read-NovaCliCapturedOutput {
    [CmdletBinding()]
    param([object[]]$OutputRecords = @())

    $records = @($OutputRecords)
    $warnings = @($records | Where-Object -FilterScript {$_ -is [System.Management.Automation.WarningRecord]})
    $results = @($records | Where-Object -FilterScript {$_ -isnot [System.Management.Automation.WarningRecord]})

    return [pscustomobject]@{Result = $results.Count -gt 0 ? $results[-1] : $null; WarningMessages = $warnings}
}

function Write-NovaCliCapturedWarning {
    [CmdletBinding()]
    param(
        [object[]]$WarningMessages = @()
    )

    foreach ($message in (Get-NovaCliReplayWarningMessage -WarningMessages $WarningMessages)) {
        Write-Warning $message
    }
}

function Get-NovaCliReplayWarningMessage {
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [object[]]$WarningMessages = @()
    )

    $messages = foreach ($warningMessage in @($WarningMessages)) {
        $text = ConvertTo-NovaCliWarningMessageText -WarningMessage $warningMessage
        if ( [string]::IsNullOrWhiteSpace($text)) {
            continue
        }

        $text
    }

    return @($messages)
}

function ConvertTo-NovaCliWarningMessageText {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)][object]$WarningMessage
    )

    if ($WarningMessage -is [System.Management.Automation.WarningRecord]) {
        return $WarningMessage.Message
    }

    return [string]$WarningMessage
}

function Invoke-NovaCliUpdateRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $result = Invoke-NovaCliUpdateCommand -Arguments $InvocationContext.Arguments -ForwardedParameters $InvocationContext.MutatingCommonParameters
    Format-NovaCliCommandResult -Command $InvocationContext.Command -Result $result
}

function Invoke-NovaCliBumpRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $result = Invoke-NovaCliBumpCommand -InvocationContext $InvocationContext
    return Format-NovaCliCommandResult -Command $InvocationContext.Command -Result $result
}

function Invoke-NovaCliNotificationRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $routeParameters = Get-NovaCliDualParameterRouteArgument -InvocationContext $InvocationContext
    Invoke-NovaCliNotificationCommand @routeParameters
}

function Invoke-NovaCliInstalledVersionCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $moduleVersion = Get-NovaCliInstalledVersion
    Format-NovaCliVersionString -Name $InvocationContext.ModuleName -Version $moduleVersion
}

function Get-NovaCliDualParameterRouteArgument {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    return @{Arguments = $InvocationContext.Arguments; CommonParameters = $InvocationContext.CommonParameters; MutatingCommonParameters = $InvocationContext.MutatingCommonParameters}
}

function Invoke-NovaCliInfoRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $commonParameters = $InvocationContext.CommonParameters
    return Get-NovaProjectInfo @commonParameters
}

function Invoke-NovaCliVersionRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    return Invoke-NovaCliVersionCommand -Arguments $InvocationContext.Arguments -ForwardedParameters $InvocationContext.CommonParameters
}

function Invoke-NovaCliDeployRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    return Invoke-NovaCliDeployCommand -Arguments $InvocationContext.Arguments -ForwardedParameters $InvocationContext.MutatingCommonParameters
}

function Invoke-NovaCliInitRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    return Invoke-NovaCliInitCommand -Arguments $InvocationContext.Arguments -ForwardedParameters $InvocationContext.MutatingCommonParameters -WhatIfEnabled:$InvocationContext.WhatIfEnabled
}

function Invoke-NovaCliCopilotRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    return Invoke-NovaCliCopilotCommand -Arguments $InvocationContext.Arguments -CommonParameters $InvocationContext.CommonParameters -MutatingCommonParameters $InvocationContext.MutatingCommonParameters
}

function Invoke-NovaCliHelpRouteCommand {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    $null = $InvocationContext
    return Get-NovaCliHelp
}

function Invoke-NovaCliHelpRequestRoute {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$HelpRequest)

    if ($HelpRequest.TargetType -eq 'Root') {
        return Get-NovaCliHelp
    }

    return Get-NovaCliCommandHelp -Command $HelpRequest.Command -View $HelpRequest.View
}

function Get-NovaCliParsedRouteMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return @{
        build = @{Parser = 'ConvertFrom-NovaBuildCliArgument'; Action = 'Invoke-NovaBuild'}
        package = @{Parser = 'ConvertFrom-NovaPackageCliArgument'; Action = 'New-NovaModulePackage'}
        publish = @{Parser = 'ConvertFrom-NovaCliArgument'; Action = 'Publish-NovaModule'}
        release = @{Parser = 'ConvertFrom-NovaCliArgument'; Action = 'Invoke-NovaRelease'}
    }
}

function Get-NovaCliRouteHandlerMap {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    return @{
        'info' = 'Invoke-NovaCliInfoRouteCommand'; 'version' = 'Invoke-NovaCliVersionRouteCommand'
        'test' = 'Invoke-NovaCliTestRouteCommand'; 'deploy' = 'Invoke-NovaCliDeployRouteCommand'
        'init' = 'Invoke-NovaCliInitRouteCommand'; 'copilot' = 'Invoke-NovaCliCopilotRouteCommand'
        'bump' = 'Invoke-NovaCliBumpRouteCommand'; 'update' = 'Invoke-NovaCliUpdateRouteCommand'
        'notification' = 'Invoke-NovaCliNotificationRouteCommand'; '--version' = 'Invoke-NovaCliInstalledVersionCommand'
        '--help' = 'Invoke-NovaCliHelpRouteCommand'
    }
}

function Get-NovaCliRouteHandlerName {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)][string]$Command)

    $handler = (Get-NovaCliRouteHandlerMap)[$Command]
    if ($null -eq $handler) {
        Stop-NovaOperation -Message "Unknown nova command: $Command. Run 'nova --help' to list available commands, or 'nova --help <command>' for command-specific help." -ErrorId 'Nova.Validation.UnknownCliCommand' -Category InvalidArgument -TargetObject $Command
    }

    return $handler
}

function Invoke-NovaCliCommandRoute {
    [CmdletBinding()]
    param([Parameter(Mandatory)][pscustomobject]$InvocationContext)

    if ($InvocationContext.IsHelpRequest) {
        return Invoke-NovaCliHelpRequestRoute -HelpRequest $InvocationContext.HelpRequest
    }

    $command = $InvocationContext.Command
    Confirm-NovaCliRoutedCommand -InvocationContext $InvocationContext -Command $command
    $parsedRoute = (Get-NovaCliParsedRouteMap)[$command]
    if ($null -ne $parsedRoute) {
        return Invoke-NovaCliParsedCommand -InvocationContext $InvocationContext -ParserCommand $parsedRoute.Parser -ActionCommand $parsedRoute.Action
    }

    $handler = Get-NovaCliRouteHandlerName -Command $command
    return & $handler -InvocationContext $InvocationContext
}
