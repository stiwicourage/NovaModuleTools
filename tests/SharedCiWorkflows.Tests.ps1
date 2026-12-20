BeforeAll {
    $script:repoRoot = Split-Path -Parent $PSScriptRoot
    $script:workflowRoot = Join-Path $script:repoRoot '.github/workflows'
    $script:sharedWorkflowPrefix = 'stiwicourage/powershell-ci/.github/workflows/'

    function Get-WorkflowText {
        param([Parameter(Mandatory)][string]$Name)

        return Get-Content -LiteralPath (Join-Path $script:workflowRoot $Name) -Raw
    }

    function Get-SharedCiReference {
        $workflowText = Get-ChildItem -LiteralPath $script:workflowRoot -Filter '*.yml' | Get-Content -Raw
        return @([regex]::Matches(($workflowText -join "`n"), 'uses: stiwicourage/powershell-ci/(\S+)@(\S+)'))
    }

    # TEMPORARY: the issue lifecycle pilot follows the mutable branch below until powershell-ci publishes the fixed
    # action. Follow-up: pin it to a commit SHA or released tag, then delete the pilot exemption and its test.
    # Every other reference must be a released tag.
    $script:pilotActionPath = 'actions/issue-lifecycle'
    $script:pilotActionRef = 'feature/issue-lifecycle'

    function Get-SharedCiReferenceVersion {
        $references = Get-SharedCiReference | Where-Object { $_.Groups[1].Value -ne $script:pilotActionPath }
        return @($references | ForEach-Object { $_.Groups[2].Value } | Sort-Object -Unique)
    }

    # Dependabot bumps every powershell-ci reference together, so the tests follow the pinned tag.
    $script:sharedVersions = Get-SharedCiReferenceVersion
    $script:sharedVersion = $script:sharedVersions | Select-Object -First 1

    function Get-SharedWorkflowReference {
        param([Parameter(Mandatory)][string]$Name)

        return [regex]::Escape("uses: $script:sharedWorkflowPrefix$Name@$script:sharedVersion")
    }
}

Describe 'Shared powershell-ci workflows' {
    It 'pins every powershell-ci reference to the same released tag' {
        $script:sharedVersions.Count | Should -Be 1
        $script:sharedVersion | Should -Match '^\d+\.\d+\.\d+$'
    }

    It 'allows only the issue lifecycle pilot action to use a non-released reference' {
        $pilot = Get-SharedCiReference | Where-Object { $_.Groups[1].Value -eq $script:pilotActionPath }

        $pilot.Count | Should -Be 1
        $pilot[0].Groups[2].Value | Should -BeExactly $script:pilotActionRef -Because 'the pilot branch is the only allowed non-released reference'
    }

    It 'keeps the issue lifecycle caller least-privilege, checkout-free, branch-filtered and per-subject serialized' {
        $text = Get-WorkflowText -Name 'Issue-Lifecycle.yml'
        $permissions = [regex]::Match($text, '(?m)^permissions:\r?\n((?:[ \t]+\S[^\r\n]*\r?\n)+)').Groups[1].Value
        $permissionLines = @($permissions -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ })

        $permissionLines | Sort-Object | Should -Be @('contents: read', 'issues: write', 'pull-requests: read')
        $text | Should -Not -Match 'actions/checkout'
        $text | Should -Match '(?ms)^  push:\r?\n    branches-ignore:\r?\n      - main\r?\n      - develop'
        $text | Should -Match ([regex]::Escape('group: issue-lifecycle-${{ github.repository }}-${{ github.event.pull_request.number || github.event.ref || github.ref }}'))
        $text | Should -Match 'cancel-in-progress: false'
    }

    It 'runs tests through the shared tests workflow with Nova settings' {
        $text = Get-WorkflowText -Name 'Tests.yml'

        $text | Should -Match (Get-SharedWorkflowReference -Name 'tests.yml')
        $text | Should -Match 'test-isolation: process'
        $text | Should -Match 'changelog-files: \./CHANGELOG\.md \./RELEASE_NOTE\.md'
        $text | Should -Match 'script-analyzer-paths: src scripts run\.ps1'
        $text | Should -Not -Match 'script-analyzer-severity' -Because 'every analyzer severity must fail the gate'
        $text | Should -Match "script-analyzer-required-version: '1\.25\.0'"
        $text | Should -Match 'artifact-name: nova-ci-artifacts'
        $text | Should -Match 'secrets: inherit'
    }

    It 'runs the shared test actions on the <Platform> platform lane' -ForEach @(
        @{ Platform = 'Windows'; Runner = 'windows-2025' }
        @{ Platform = 'Linux'; Runner = 'ubuntu-24.04' }
        @{ Platform = 'macOS'; Runner = 'macos-15' }
    ) {
        $text = Get-WorkflowText -Name 'Run-Platform-Matrix.yml'

        $text | Should -Match "platform: $Platform\s+runner: $Runner"
    }

    It 'runs every platform lane through the pinned shared test actions without analyzer, changelog, or coverage-upload jobs' {
        $text = Get-WorkflowText -Name 'Run-Platform-Matrix.yml'

        $text | Should -Match ([regex]::Escape("uses: stiwicourage/powershell-ci/actions/install-ps-modules@$script:sharedVersion"))
        $text | Should -Match ([regex]::Escape("uses: stiwicourage/powershell-ci/actions/nova-test@$script:sharedVersion"))
        $text | Should -Match 'fail-fast: false'
        $text | Should -Match 'runs-on: \$\{\{ matrix\.runner \}\}'
        $text | Should -Match 'test-isolation: process'
        $text | Should -Match 'name: nova-platform-\$\{\{ matrix\.platform \}\}'
        $text | Should -Not -Match '\.github/workflows/tests\.yml'
        $text | Should -Not -Match '(?i)codescene'
        $text | Should -Not -Match 'secrets:'
    }

    It 'publishes through the shared publish workflow with build validation tests' {
        $text = Get-WorkflowText -Name 'Publish.yml'

        $text | Should -Match (Get-SharedWorkflowReference -Name 'publish.yml')
        $text | Should -Match 'test-command: Test-NovaBuild'
        $text | Should -Match 'secrets: inherit'
    }

    It 'runs security scans through the shared security workflows' -ForEach @(
        @{ Name = 'codeql.yml' }
        @{ Name = 'powershell-analyzer.yml' }
        @{ Name = 'dependency-review.yml' }
    ) {
        Get-WorkflowText -Name 'Security.yml' | Should -Match (Get-SharedWorkflowReference -Name $Name)
    }

    It 'keeps no repository-owned copies of the shared CI implementation' -ForEach @(
        @{ RelativePath = '.github/actions' }
        @{ RelativePath = 'scripts/build/ci' }
        @{ RelativePath = '.github/workflows/powershell.yml' }
        @{ RelativePath = '.github/workflows/dependency-review.yml' }
    ) {
        Join-Path $script:repoRoot $RelativePath | Should -Not -Exist
    }
}
