function Get-NovaCliConfirmDecision {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][char]$KeyChar)

    $key = ($KeyChar.ToString()).ToUpperInvariant()
    if ($key -in 'Y', 'A') {
        return $true
    }

    if ($key -in 'N', 'L', 'S') {
        return $false
    }

    return $null
}

function Read-NovaCliConsoleKeyChar {
    [CmdletBinding()]
    param()

    return (Invoke-NovaCliConsoleReadKey).KeyChar
}

function Invoke-NovaCliConsoleReadKey {
    [CmdletBinding()]
    param()

    $consoleReader = Get-NovaCliConsoleReadKeyReader
    return & $consoleReader
}

function Invoke-NovaCliNativeConsoleReadKey {
    [CmdletBinding()]
    param([scriptblock]$Reader)

    if ($null -eq $Reader) {
        $Reader = Get-NovaCliNativeConsoleReadKeyReader
    }

    return & $Reader
}

function Get-NovaCliNativeConsoleReadKeyReader {
    [CmdletBinding()]
    [OutputType([scriptblock])]
    param()

    return [scriptblock]::Create('[Console]::ReadKey($true)')
}

function Get-NovaCliConsoleReadKeyReader {
    [CmdletBinding()]
    [OutputType([scriptblock])]
    param()

    return [scriptblock]::Create('Invoke-NovaCliNativeConsoleReadKey')
}

function Read-NovaCliPromptKey {
    [CmdletBinding()]
    [OutputType([char])]
    param()

    try {
        return Read-NovaCliConsoleKeyChar
    } catch {
        return [char]0
    }
}

function Get-NovaCliConfirmResponseKey {
    [CmdletBinding()]
    [OutputType([char])]
    param()

    $response = Get-NovaEnvironmentVariableValue -Name 'NOVA_CLI_CONFIRM_RESPONSE'
    if ( [string]::IsNullOrWhiteSpace($response)) {
        return $null
    }

    return [char]$response[0]
}

function Get-NovaCliCommandPromptKey {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Message
    )

    $configuredResponse = Get-NovaCliConfirmResponseKey
    if ($null -ne $configuredResponse) {
        return $configuredResponse
    }

    Write-Host 'Confirm'
    Write-Host $Message
    Write-Host -NoNewline '[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  (default is "Y"): '
    return Read-NovaCliPromptKey
}

function Get-NovaCliCommandCancellationInfo {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Command, [Parameter(Mandatory)][char]$KeyChar)

    $isSuspend = ($KeyChar.ToString()).ToUpperInvariant() -eq 'S'
    $message = $isSuspend ? 'Suspend is not supported in nova CLI mode. Operation cancelled.' : 'Operation cancelled.'
    $errorId = $isSuspend ? 'Nova.Workflow.CliSuspendNotSupported' : 'Nova.Workflow.CliOperationCancelled'

    return [pscustomobject]@{Command = $Command; Message = $message; ErrorId = $errorId}
}

function Confirm-NovaCliCommandAction {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Command)

    $message = "Continue with 'nova $Command'?"
    do {
        $keyChar = Get-NovaCliCommandPromptKey -Message $message
        if ($keyChar -eq [char]13 -or $keyChar -eq [char]10) {
            Write-Host
            return
        }

        $isHandled = Complete-NovaCliCommandConfirmation -Command $Command -KeyChar $keyChar
    } while (-not $isHandled)
}

function Complete-NovaCliCommandConfirmation {
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$Command, [Parameter(Mandatory)][char]$KeyChar)

    $decision = Get-NovaCliConfirmDecision -KeyChar $KeyChar
    Write-Host ($null -eq $decision ? '' : $KeyChar)
    if ($decision -eq $false) {
        $cancellation = Get-NovaCliCommandCancellationInfo -Command $Command -KeyChar $KeyChar
        Stop-NovaOperation -Message $cancellation.Message -ErrorId $cancellation.ErrorId -Category OperationStopped -TargetObject $cancellation.Command
    }

    return $null -ne $decision
}
