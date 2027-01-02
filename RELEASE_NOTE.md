# Release notes

This file summarizes the release notes for NovaModuleTools. **UNRELEASED** changes will be included in the next **stable** release!

## [Unreleased]

### Added

### Changed

### Deprecated

### Removed

### Fixed

- The "PSModuleUpdate is not installed" update-check warning is no longer printed in CI runs (`CI` is set to a
  non-empty value other than `false` or `0`); behavior outside CI is unchanged.
- `% nova test --help` now correctly says that `--build` runs the build-validation integration tests instead of
  rebuilding
  the project. `% nova test` maps to `Invoke-NovaTest` and `% nova test --build` maps to `Test-NovaBuild`; behavior is
  unchanged.

### Security

## [3.6.0] - 2026-12-09

### Changed

- The update notification now uses `PSModuleUpdate` for its lookup and is no longer skipped when the lookup takes longer
  than 3 seconds. It suggests `nova update` when `PSModuleUpdate` 1.0.0 or later is not installed.

## [3.5.2] - 2026-12-09

### Fixed

- `nova update` no longer fails with "The native worker requires the current built PMU module instance". It now requires
  `PSModuleUpdate` 1.0.0 or later and installs it for you when needed.

## [3.5.1] - 2026-12-06

### Changed

- Schema export during `Invoke-NovaBuild` is now opt-in via `"ExportProjectJsonSchema": true` in `project.json`.

### Fixed

- Builds no longer write NovaModuleTools' schema to `docs/schema/v*/project.json` in your project. You can delete any stray copies and remove a `.gitignore` entry for `/docs/schema/` that you added as a workaround.

## [3.5.0] - 2026-11-22

### Added

- Git-enabled `% nova init` projects now start with `chore: Initial commit`, bypassing verification hooks once so hooks that require `HEAD` can work afterward. Existing repositories are not automatically committed; missing Git identity leaves the project intact with recovery guidance.

### Changed

- `Update-NovaModuleTool` and `% nova update` now install updates through `PSModuleUpdate`, which verifies the new version before activating it and keeps the installed scope. The first run installs `PSModuleUpdate` for the current user when missing; all-users installs need an elevated session. Update warnings now suggest `Update-NovaModuleTool`.

### Fixed

- `% nova bump`, `Update-NovaModuleVersion`, and `Invoke-NovaRelease` only treat a `!` after the commit type or an uppercase `BREAKING CHANGE:` / `BREAKING-CHANGE:` footer as a breaking change, and only semantic-version tags such as `1.2.3` or `v1.2.3` start the commit range.
- `% nova publish -l -s` and local release now use numeric version directories, for example `Modules/MyModule/0.1.1/` for `0.1.1-preview`. Republishing replaces only that numeric version, preserves other versions and legacy flat files, and local publish loads the exact newly published manifest. Custom paths still mean the modules root; existing flat installations are not automatically removed.

## [3.4.2] - 2026-10-12

### Fixed

- `Update-NovaModuleVersion`, `% nova bump`, and `Invoke-NovaRelease` now keep an exact stable `1.0.0` on `1.0.0` for the first stable release, even when the detected history is fix, feature, or breaking-change based.
    - Preview bumps from exact stable `1.0.0` still move to `1.0.1-preview`.

## [3.4.1] - 2026-10-08

### Fixed

- `Invoke-NovaTest` now keeps coverage measurement, coverage thresholds, and generated test artifacts aligned with the selected project root even when you switch between sibling projects with `Set-Location` in the same PowerShell session.

## [3.4.0] - 2026-10-07

### Added

- `project.json` now supports `Manifest.PrivateData` for arbitrary consumer-defined module manifest metadata.
    - Nova still uses `New-ModuleManifest` for the standard manifest flow, but now serializes structured `PrivateData` itself so nested values remain valid in the generated `.psd1`.
    - Generated manifests preserve both `PrivateData.PSData` and custom `Manifest.PrivateData` entries, and reject reserved-key collisions instead of overwriting manifest metadata silently.

### Fixed

- `Update-NovaModuleTool` and `% nova update` now keep self-update failure details and recovery guidance on separate terminal lines so the error is easier to scan.

## [3.3.1] - 2026-07-15

### Fixed

- `Invoke-NovaTest`, `Test-NovaBuild`, and `% nova test` now stay on Nova's supported `Pester 5.x` range and stop with a clear error instead of trying to run with an installed `Pester 6.x` version.

## [3.3.0] - 2026-06-16

### Changed

- The shipped Agentic Copilot scaffold now includes tighter review, release, testing, and analyzer guidance so generated projects inherit the latest workflow guardrails and validation expectations.

### Fixed

- `Test-NovaBuild` and `% nova test -b` now complete with a visible warning when a project has no `*.Integration.Tests.ps1` files, and the guidance now explains where build-validation tests belong plus when to use `Invoke-NovaTest` instead.
- The packaged example scaffold now includes a minimal build-validation integration test that resolves the generated project name before importing the built module and checking `Get-ExampleGreeting`, so `nova init -e` projects can pass `Test-NovaBuild`.

## [3.2.0] - 2026-05-31

### Added

- `nova init` now injects a `"$schema"` property into new projects pointing to the hosted versioned JSON schema, enabling VS Code IntelliSense, autocomplete, and hover descriptions while editing `project.json`.
    - `nova init` also writes `.vscode/settings.json` mapping `project.json` to the schema URL so VS Code trusts it automatically — no manual "Allow" step required.
- Added `Invoke-NovaTest` as the dedicated PowerShell unit-test command.
    - `% nova test` now maps to `Invoke-NovaTest`.
    - Unit-test NUnit results are now written to `artifacts/UnitTestResults.xml`.
    - `Invoke-NovaTest` now supports guarded runtime-only test-data injection through `-PesterConfigurationOverride`, limited in v1 to `Run.Container` entries such as `New-PesterContainer -Data @{ Credential = $credential }`.

### Changed

- `Get-NovaProjectInfo` now matches the CLI version split on the PowerShell surface.
    - Use `-Installed` for the installed current project/module version.
    - Use `-InstalledNovaVersion` for the installed `NovaModuleTools` version.
- `Update-NovaModuleTool` now suggests `Get-NovaProjectInfo -InstalledNovaVersion` after a successful self-update.
- `Test-NovaBuild` is now the build-validation integration-test command instead of the combined default test entry point.
    - `% nova test --build` and `% nova test -b` now map to `Test-NovaBuild`.
    - Build-validation NUnit results continue to use `artifacts/TestResults.xml`.
- Repository and CI quality loops now run `Invoke-NovaTest` before `Test-NovaBuild` when tests are enabled.

### Removed

- Boolean `Package.Latest` values (`true` / `false`) are no longer accepted. Passing them now throws with a migration message pointing to `"always"` or `"never"`. The JSON schema also rejects boolean values for this field.

### Fixed

- `Publish-NovaModule` no longer loses its completion summary after local publish import or CI session refresh steps reload the module.
- `Test-NovaBuild` and `% nova test` now keep the Nova progress display visibly active during long Pester runs instead of appearing stuck on one step while tests continue.
    - During the long Pester phase, Nova now drives the progress bar from discovered and completed Pester tests instead of elapsed time, keeps the progress text simple, and still shows configured Pester output such as `Pester.Output.Verbosity = "Detailed"`.
- Invalid `Package.Types` values in `project.json` now show the accepted values (`NuGet`, `Zip`, `.nupkg`, `.zip`) directly in VS Code instead of the raw regex pattern.

## [3.1.0] - 2026-05-24

### Added

- Added `Invoke-NovaAgenticCopilotScaffold` and `% nova copilot` for adding or refreshing Nova's managed Agentic Copilot workflow in an existing project.
    - The workflow reads `ProjectName` and `Description` from `project.json`, requires an explicit `ShortName` on every run, and stops with a clear validation error when the target project metadata is missing or invalid.
    - Nova refreshes only its managed Agentic Copilot files and folders, while `README.md`, `CHANGELOG.md`, and `RELEASE_NOTE.md` are created only when they are missing.
    - The command prompts before overwrite by default and supports non-interactive execution only through `-OverrideWarning` / `--override-warning` / `-o`.

### Changed

- `Deploy-NovaPackage` now shows clearer terminal feedback during raw package uploads, including a concise pre-flight summary, progress across multiple artifacts, and a short verification hint after success.
- `Get-NovaProjectInfo` now explains how to recover when `-Path` is invalid or the target folder is not a Nova project root.
- `Get-NovaUpdateNotificationPreference -Verbose` now tells you whether Nova is using a stored update-notification preference or the built-in default, and the help now points to the matching `% nova notification` workflow.
- `Initialize-NovaModule` now shows scaffold progress, ends with the project root and the next suggested cmdlet, and gives clearer recovery guidance when the target project folder already exists.
- `Install-NovaCli` now prints the installed launcher path, suggests the next command to run, and gives a clearer `PATH` warning when the launcher directory is not yet available from the shell.
- `Invoke-NovaAgenticCopilotScaffold` now shows apply progress, ends with the project root plus suggested review and validation steps, and gives clearer cancellation guidance when the overwrite warning is declined.
- `Invoke-NovaBuild` now shows progress for the main build phases, ends with the output module directory plus the next suggested validation step, and explains the refreshed session when `-ContinuousIntegration` reloads the built module.
- `Invoke-NovaCli` now treats blank command input as root help, reports unknown commands with clearer recovery guidance, and ships a dedicated help topic for the PowerShell wrapper surface.
- `Invoke-NovaRelease` now shows progress for the main release phases, ends with the publish target plus a next-step hint, and uses a plan summary instead of a success summary when `-WhatIf` previews the release.
- `New-NovaModulePackage` now shows progress for build validation and artifact creation, ends with the package target plus the next suggested deployment step, and uses a package-plan summary in `-WhatIf` mode.
- `Publish-NovaModule` now shows progress for build validation, publish, local import, and CI restore phases, ends with the publish target plus a suggested verification step, and uses a publish-plan summary in `-WhatIf` mode.
- `Set-NovaUpdateNotificationPreference` now ends with a clear success or preview summary, prints the settings file path, suggests `Get-NovaUpdateNotificationPreference` as the next verification step, and gives a more actionable validation error when no enable/disable switch is supplied.
- `Test-NovaBuild` now shows progress across the main test phases, ends with the result file path plus a coverage summary and next-step hint when tests pass, uses a test-plan summary in `-WhatIf` mode, and fails with more actionable guidance when Pester or coverage checks fail.
- `Update-NovaModuleTool` now ends with a visible up-to-date, preview, cancelled, or updated summary, skips prerelease confirmation during `-WhatIf`, shows progress for the actual self-update step, and suggests `Get-NovaProjectInfo -Installed` after a successful update.
- `Update-NovaModuleVersion` now ends with a visible preview, cancelled, or updated summary, prints the resolved version file plus the detected/applied release label, shows progress while writing `project.json`, and suggests the next command to run after the bump.

### Fixed

- PowerShell command help `RELATED LINKS` now use valid help-topic links instead of broken or non-help targets.

## [3.0.1] - 2026-05-18

### Fixed

- The Agentic Copilot starter shipped by `nova init` no longer tells generated projects to use a `run.ps1` quality wrapper that the template does not include.
- `nova init --example` now ships the packaged example with source-mirrored tests and code coverage enabled by default, so `Test-NovaBuild` works before a build and measures `src/**/*.ps1`.

## [3.0.0] - 2026-05-17

### Added

- `Initialize-NovaModule` and `% nova init` now offer an optional **Agentic Copilot** starter package in both the minimal and example interactive scaffold flows.
    - The starter package follows a filtered mirror of Nova's maintained agentic guidance so newly scaffolded projects receive a broader Nova-style agentic baseline without Nova-specific surfaces.
    - When Git is enabled in either scaffold flow, Nova now creates or updates a default `.gitignore` in the generated project root and only appends the missing Nova-managed artifact entries instead of overwriting existing ignore rules.
    - Before the first interactive scaffold question, Nova now checks for newer NovaModuleTools releases and reuses the same non-blocking update warning behavior already used by build.
- `Test-NovaBuild` and `% nova test` now enforce `Pester.CodeCoverage.CoveragePercentTarget` from `project.json` when `CodeCoverage.Enabled` is `true`, so coverage gates work without extra external tooling.

### Changed

- New projects now start with Nova's default Pester `CodeCoverage` block in both the minimal template and packaged example `project.json`, with `Enabled=false`, shared `src/` coverage paths, JaCoCo output, and a `90` percent target ready to opt into.

## [2.4.0] - 2026-05-10
### Changed
- `Package.Latest` in `project.json` now accepts the policy values `"never"`, `"stable"`, and `"always"`.
    - Use `"stable"` when the floating `latest` package alias should follow stable package versions only.

### Deprecated
- Boolean `Package.Latest` values are deprecated and still map to `"always"` / `"never"` for now.
    - Migrate to the string-based policy values before the next major version.


## [2.3.1] - 2026-05-08
### Fixed
- `nova bump` and `Update-NovaModuleVersion` now reuse parent Git repository history when a project lives in a nested folder, instead of falling back to `Patch`.
- Non-git bump flows now stop with a clear override-warning requirement instead of presenting `Patch | Commits: 0` as if the value had been inferred automatically.


## [2.3.0] - 2026-05-06
### Changed
- Prerelease self-update confirmation now defaults to `No`.
    - `Update-NovaModuleTool`, `Update-NovaModuleTools`, and `% nova update` now require an explicit `Y` before a prerelease self-update continues.


### Fixed
- Nova-managed CI/CD test flows now pull in `Pester 5.7.1` again through the published `NovaModuleTools` manifest.
    - Existing CI/CD workflows no longer need their own `Pester` installation step just to keep project tests working.
    - `Test-NovaBuild` now fails with a clear dependency error when `Pester` is missing.


## [2.2.0] - 2026-05-06 [YANKED]
This release was yanked because it removed the implicit `Pester` dependency before Nova's CI/CD test flow installed `Pester` explicitly. Projects using `NovaModuleTools 2.2.0` could fail to run tests in CI/CD unless maintainers added their own `Pester` installation step. The regression was fixed in `2.3.0`.


### Changed
- `Invoke-NovaRelease` now aligns with `Publish-NovaModule` and `% nova release` by accepting `-Local`, `-Repository`,
  `-ModuleDirectoryPath`, and `-ApiKey` directly.
    - Existing automation should move away from deprecated `-PublishOption` usage.
- Stable `0.y.z` bump planning now stays on the major-zero line even when commit history implies a breaking change.
    - Nova now plans the next minor version instead of auto-jumping to `1.0.0`.
- `Update-NovaModuleVersion -Preview` and `% nova bump --preview` now enter the preview track deterministically from stable versions.
    - Stable versions always become the next patch preview, for example `0.2.0 -> 0.2.1-preview`.


## [2.1.0] - 2026-04-29
### Added
- `Install-NovaCli` and a packaged `nova` launcher now let macOS and Linux users install and run `nova` directly from zsh or bash.
- Mutating Nova commands now support native `-WhatIf` / `-Confirm`, and the routed CLI now supports `--what-if`, `--confirm`, and `--verbose` without dropping into PowerShell's `Suspend` prompt.
- Self-update support is now available through `Update-NovaModuleTool`, `Update-NovaModuleTools`, and `nova update`, with matching notification preference commands and CLI routes.
- `nova version --installed` / `-i` now shows the installed NovaModuleTools version beside the current project version.
- `Test-NovaBuild -Build` and `nova test --build` can now rebuild the project before running Pester.
- `Update-NovaModuleVersion -Preview` and `nova bump --preview` now support explicit preview-version iteration.
- `New-NovaModulePackage` / `nova package` and `Deploy-NovaPackage` / `nova deploy` now add generic package build and raw upload workflows.
- `-SkipTests` / `--skip-tests` and `-ContinuousIntegration` / `--continuous-integration` now support CI-oriented package, publish, release, and versioning flows.


### Changed
- Nova now uses the Nova command model and a CLI-native help system as the primary workflow surface.
- `Publish-NovaModule -Local` and `nova publish --local` now reload the published module from the local install path into the current PowerShell session.


### Removed
- **BREAKING CHANGE**: Legacy `MT` commands were removed in favor of the Nova command model.
- **BREAKING CHANGE**: `New-NovaModule` was renamed to `Initialize-NovaModule` without compatibility aliases.


### Fixed
- Invalid `nova help` invocations now return Nova's structured CLI validation errors.
- Empty or unsupported `project.json` configuration now fails fast with clearer validation messages.


## [1.9.1] - 2026-04-10
### Added
- Introduced the Nova command model and the `nova` root command together with the core public NovaModuleTools cmdlets.


### Deprecated
- `MT` commands and MT-branded documentation were deprecated in favor of the Nova command model.


### Fixed
- Resource lookup now behaves correctly when commands run from source or built `dist/` module contexts.


## [1.8.0] - 2026-04-08
### Added
- Added `BuildRecursiveFolders`, `SetSourcePath`, and `FailOnDuplicateFunctionNames` project settings for more explicit build control.


### Changed
- Build output is now generated in a deterministic file order, with `classes -> public -> private` load sequencing.


## [1.3.0] - 2025-09-23
### Added
- Resource format files named `Name.format.ps1xml` are now imported automatically through the generated module manifest.


## [1.2.0] - 2025-09-17
### Added
- Added `src/classes` support, and `Initialize-NovaModule` now creates the classes directory for new projects.


### Fixed
- Version updates now support build tags and improved semantic-version handling.


## [1.1.3] - 2025-09-14
### Added
- `Update-NovaModuleVersion` now supports preview tags, and project/build metadata now follows semver naming more consistently.
- Preview builds can now use `preview` or `prerelease` labels, for example `1.2.3-preview`.


## [1.1.0] - 2025-08-28
### Added
- Generated module manifests now include `AliasesToExport`, so exported aliases load without extra manual import work.


## [1.0.0] - 2025-03-11
### Added
- Added the optional `CopyResourcesToModuleRoot` project setting so resource files can be copied to the module root when needed.


### Fixed
- **BREAKING CHANGE**: `ProjecUri` was corrected to `ProjectUri`, and existing projects need a manual setting update.


## [0.0.9] - 2024-07-17
### Fixed
- `Invoke-NovaBuild` no longer fails when tag filters are empty.


## [0.0.7] - 2024-07-17
### Added
- The `Manifest` section in `project.json` now supports the full set of `New-ModuleManifest` parameters.


### Fixed
- The example project README now points users to the supported repository-root and Gallery workflows.
- Corrected the `ProjectUri` setting name in project metadata guidance.


## [0.0.6] - 2024-07-08
### Added
- `Test-NovaBuild` now supports include/exclude tag filtering.


## [0.0.5] - 2024-07-05
### Added
- Module initialization now prints more progress detail while a project is being created.


### Fixed
- New projects now initialize Git automatically when requested.
- Skipping tests during project creation no longer leaves behind an empty `tests` folder.


## [0.0.4] - 2024-06-25
### Added
- First PowerShell Gallery release of NovaModuleTools with the initial module workflow support.

[Unreleased]: https://github.com/stiwicourage/NovaModuleTools/compare/3.6.0...HEAD
[3.6.0]: https://github.com/stiwicourage/NovaModuleTools/compare/3.5.2...3.6.0
[3.5.2]: https://github.com/stiwicourage/NovaModuleTools/compare/3.5.1...3.5.2
[3.5.1]: https://github.com/stiwicourage/NovaModuleTools/compare/3.5.0...3.5.1
[3.5.0]: https://github.com/stiwicourage/NovaModuleTools/compare/3.4.2...3.5.0
[3.4.2]: https://github.com/stiwicourage/NovaModuleTools/compare/3.4.1...3.4.2
[3.4.1]: https://github.com/stiwicourage/NovaModuleTools/compare/3.4.0...3.4.1
[3.4.0]: https://github.com/stiwicourage/NovaModuleTools/compare/3.3.1...3.4.0
[3.3.1]: https://github.com/stiwicourage/NovaModuleTools/compare/3.3.0...3.3.1
[3.3.0]: https://github.com/stiwicourage/NovaModuleTools/compare/3.2.0...3.3.0
[3.2.0]: https://github.com/stiwicourage/NovaModuleTools/compare/3.1.0...3.2.0
[3.1.0]: https://github.com/stiwicourage/NovaModuleTools/compare/3.0.1...3.1.0
[3.0.1]: https://github.com/stiwicourage/NovaModuleTools/compare/3.0.0...3.0.1
[3.0.0]: https://github.com/stiwicourage/NovaModuleTools/compare/2.4.0...3.0.0
[2.4.0]: https://github.com/stiwicourage/NovaModuleTools/compare/2.3.1...2.4.0
[2.3.1]: https://github.com/stiwicourage/NovaModuleTools/compare/2.3.0...2.3.1
[2.3.0]: https://github.com/stiwicourage/NovaModuleTools/compare/2.2.0...2.3.0
[2.2.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_2.1.0...2.2.0
[2.1.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_2.0.0...Version_2.1.0
[1.9.1]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_1.8.0...Version_1.9.1
[1.8.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_1.7.0...Version_1.8.0
[1.3.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_1.2.5-preview...Version_1.3.0
[1.2.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_1.1.4-preview...Version_1.2.0
[1.1.3]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_1.1.0...Version_1.1.3
[1.1.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_1.0.0...Version_1.1.0
[1.0.0]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_0.0.9...Version_1.0.0
[0.0.9]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_0.0.8...Version_0.0.9
[0.0.7]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_0.0.6...Version_0.0.7
[0.0.6]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_0.0.5...Version_0.0.6
[0.0.5]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_0.0.4...Version_0.0.5
[0.0.4]: https://github.com/stiwicourage/NovaModuleTools/compare/Version_0.0.3...Version_0.0.4
