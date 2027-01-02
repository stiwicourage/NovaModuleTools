@{
    Command = 'test'
    Summary = 'Run Pester tests for the project.'
    Usage = 'nova test [<options>]'
    Description = @(
        'Run Pester tests for the current project.',
        'nova test runs the unit-test workflow (PowerShell equivalent: Invoke-NovaTest) and writes artifacts/UnitTestResults.xml.',
        'nova test --build runs the build-validation integration tests against the built module (PowerShell equivalent: Test-NovaBuild) and writes artifacts/TestResults.xml.',
        'For more information, documentation, and examples, visit:',
        'https://www.novamoduletools.com/core-workflows.html#test'
    )
    Options = @(
        @{
            Short = '-b'
            Long = '--build'
            Placeholder = ''
            Description = 'Run the build-validation integration tests (Test-NovaBuild) instead of the unit tests.'
        },
        @{
            Short = '-v'
            Long = '--verbose'
            Placeholder = ''
            Description = 'Show verbose output for this command. Use ''nova -v'' at the root level when you want the installed NovaModuleTools version.'
        },
        @{
            Short = '-w'
            Long = '--what-if'
            Placeholder = ''
            Description = 'Preview the test workflow without running Pester or writing artifacts.'
        },
        @{
            Short = '-c'
            Long = '--confirm'
            Placeholder = ''
            Description = 'Request CLI confirmation before the test workflow runs.'
        }
    )
    Examples = @(
        @{
            Command = 'nova test'
            Description = 'Run the project unit tests (Invoke-NovaTest).'
        },
        @{
            Command = 'nova test --build'
            Description = 'Run the build-validation integration tests (Test-NovaBuild).'
        },
        @{
            Command = 'nova test -w'
            Description = 'Preview the test workflow without running tests.'
        }
    )
}
