BeforeAll {
    $projectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
    . (Join-Path $projectRoot 'src/private/shared/GetNovaPropertyValue.ps1')
    . (Join-Path $projectRoot 'src/private/quality/WriteNovaPesterExecutionOutput.ps1')
}

Describe 'Write-NovaPesterExecutionOutput' {
    BeforeEach {
        Mock Write-Host {}
        Mock Write-Information {}
    }

    It 'writes pending host information records, tracks discovery, and advances the cursor' {
        $execution = [pscustomobject]@{
            PowerShell = [pscustomobject]@{
                Streams = [pscustomobject]@{
                    Information = @(
                        [pscustomobject]@{
                            Tags = @('PSHOST')
                            MessageData = [pscustomobject]@{
                                Message = 'Discovery found 2 tests in 50ms.'
                                NoNewLine = $false
                                ForegroundColor = $null
                                BackgroundColor = $null
                            }
                        }
                        [pscustomobject]@{
                            Tags = @('PSHOST')
                            MessageData = [pscustomobject]@{
                                Message = '  [+] first'
                                NoNewLine = $true
                                ForegroundColor = 'DarkGreen'
                                BackgroundColor = $null
                            }
                        }
                        [pscustomobject]@{
                            Tags = @('PSHOST')
                            MessageData = [pscustomobject]@{
                                Message = ' second'
                                NoNewLine = $false
                                ForegroundColor = 'DarkGray'
                                BackgroundColor = $null
                            }
                        }
                    )
                }
            }
            CompletedTestCount = 0
            NextInformationRecordIndex = 0
            TotalTestCount = $null
        }

        Write-NovaPesterExecutionOutput -Execution $execution
        Write-NovaPesterExecutionOutput -Execution $execution

        $execution.NextInformationRecordIndex | Should -Be 3
        $execution.CompletedTestCount | Should -Be 1
        $execution.TotalTestCount | Should -Be 2
        Should -Invoke Write-Host -Times 1 -ParameterFilter {
            $Object -eq '  [+] first' -and $NoNewline -and $ForegroundColor -eq 'DarkGreen'
        }
        Should -Invoke Write-Host -Times 1 -ParameterFilter {
            $Object -eq ' second' -and -not $NoNewline -and $ForegroundColor -eq 'DarkGray'
        }
        Should -Invoke Write-Information -Times 0
    }

    It 'forwards non-host information records through Write-Information' {
        $execution = [pscustomobject]@{
            PowerShell = [pscustomobject]@{
                Streams = [pscustomobject]@{
                    Information = @(
                        [pscustomobject]@{
                            Tags = @('Pester')
                            MessageData = 'discovery'
                        }
                    )
                }
            }
            NextInformationRecordIndex = 0
        }

        Write-NovaPesterExecutionOutput -Execution $execution

        $execution.NextInformationRecordIndex | Should -Be 1
        Should -Invoke Write-Host -Times 0
        Should -Invoke Write-Information -Times 1 -ParameterFilter {
            $MessageData -eq 'discovery' -and $Tags.Count -eq 1 -and $Tags[0] -eq 'Pester' -and $InformationAction -eq 'Continue'
        }
    }

    It 'initializes the record index to zero when the property value is null' {
        $execution = [pscustomobject]@{
            PowerShell = [pscustomobject]@{
                Streams = [pscustomobject]@{Information = @()}
            }
            CompletedTestCount = 0
            TotalTestCount = $null
            NextInformationRecordIndex = $null
        }

        Write-NovaPesterExecutionOutput -Execution $execution

        $execution.NextInformationRecordIndex | Should -Be 0
    }
}

Describe 'Get-NovaPesterExecutionInformationRecordBuffer' {
    It 'returns an empty array when the execution has no PowerShell' {
        $execution = [pscustomobject]@{PowerShell = $null}
        $result = @(Get-NovaPesterExecutionInformationRecordBuffer -Execution $execution)
        $result.Count | Should -Be 0
    }
}
