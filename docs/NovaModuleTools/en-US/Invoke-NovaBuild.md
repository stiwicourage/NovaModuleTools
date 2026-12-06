---
document type: cmdlet
external help file: NovaModuleTools-Help.xml
HelpUri: 'https://www.novamoduletools.com/core-workflows.html#build'
Locale: en-US
Module Name: NovaModuleTools
ms.date: 04/25/2026
PlatyPS schema version: 2024-05-01
title: Invoke-NovaBuild
---

# Invoke-NovaBuild

## SYNOPSIS

Builds the current NovaModuleTools project into a ready-to-import PowerShell module.

## SYNTAX

### __AllParameterSets

```text
PS> Invoke-NovaBuild [-ContinuousIntegration] [-OverrideWarning] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION

`Invoke-NovaBuild` runs the NovaModuleTools build pipeline for the current project.

This command supports `-WhatIf` and `-Confirm` through PowerShell `SupportsShouldProcess`. Use `-WhatIf` to preview the build target without clearing `dist/` or generating new build output.

During a real build, Nova shows progress for the main build phases and ends with the output module directory plus the next suggested validation step.

Nova does not write anything under `docs/` during a build unless `project.json` sets `ExportProjectJsonSchema` to `true`; that opt-in exports the NovaModuleTools `project.json` schema to `docs/schema/v{major}/project.json`.

Use `-ContinuousIntegration` when the same PowerShell session needs to keep using the freshly built `dist/` module after the build completes. In CI/self-hosting flows, that re-activates the built module before the command returns.

Use `-OverrideWarning` only when you intentionally want to continue a build even though a file under `src/public`
contains zero or multiple top-level functions. The normal build guard stops there because those layouts can leak helper functions into the public API surface.

The command:

1. clears the existing `dist/` output
2. generates the module `.psm1`
3. validates duplicate top-level function names when enabled
4. writes the module manifest
5. builds external help from the Markdown files under `docs/<ProjectName>/`
6. copies project resources into the built module output

To update the installed `NovaModuleTools` module itself, use `Update-NovaModuleTool` (alias:
`Update-NovaModuleTools`).

Use `Set-NovaUpdateNotificationPreference` or `Get-NovaUpdateNotificationPreference` when you want to control whether prerelease self-updates are eligible.

If `Invoke-NovaBuild` detects that a newer `NovaModuleTools` release or prerelease is available after the build, the warning includes the recommended update command together with the release notes link from the installed module manifest.

If `SetSourcePath` is enabled, the generated `.psm1` includes `# Source:` markers before each source block.

If `Preamble` is configured, those lines are written at the very top of the generated `.psm1` before the rest of the module content.

## EXAMPLES

### EXAMPLE 1

```text
PS> Invoke-NovaBuild
```

Builds the current project into `dist/<ProjectName>/`, prints the output module directory, and suggests `Test-NovaBuild` as the next validation step.

### EXAMPLE 2

```text
PS> Invoke-NovaBuild -Verbose
```

Builds the current project, shows phase progress for the build workflow, and writes verbose details from the underlying build helpers.

### EXAMPLE 3

```text
PS> Invoke-NovaBuild -WhatIf
```

Previews the build action without resetting `dist/` or generating module output.

### EXAMPLE 4

```text
PS> Invoke-NovaBuild -Confirm
```

Prompts before the build workflow runs when confirmation is required.

### EXAMPLE 5

```text
PS> Invoke-NovaBuild -ContinuousIntegration
```

Builds the project and then re-imports the freshly built `dist/<ProjectName>/<ProjectName>.psd1` so later CI steps in the same session use the updated build output.

## PARAMETERS

### -ContinuousIntegration

Re-import the freshly built module from `dist/` before the command returns.

Use this in CI/self-hosting flows when later commands in the same PowerShell session must run against the freshly built module state instead of the previously loaded copy.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: [ ]
ParameterSets:
  - Name: (All)
    Position: Named
    IsRequired: false
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: [ ]
HelpMessage: ''
```

### -OverrideWarning

Continue the build when the `src/public` layout guard reports that a public file does not contain exactly one top-level function.

Use this only when you intentionally accept the warning and still want the current build to proceed.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: [ ]
ParameterSets:
  - Name: (All)
    Position: Named
    IsRequired: false
    ValueFromPipeline: false
    ValueFromPipelineByPropertyName: false
    ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: [ ]
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -ProgressAction, -Verbose, -WarningAction, -WarningVariable, -WhatIf, and -Confirm. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### None

You can't pipe objects to this cmdlet.

## OUTPUTS

### None

This cmdlet does not emit an output object.

## NOTES

Run this command from the project root so `project.json`, `src/`, `docs/<ProjectName>/`, and `tests/` resolve correctly.

`Invoke-NovaBuild` uses `SupportsShouldProcess`, so `Get-Help Invoke-NovaBuild -Full` shows the native `-WhatIf` and
`-Confirm` behavior.

When `-ContinuousIntegration` is used together with a real build, the command re-imports the freshly built module after the build succeeds. `-WhatIf` previews remain side-effect free and do not change the loaded module state.

Files under `src/public` are expected to contain exactly one top-level function each. Use `-OverrideWarning` only when you intentionally want to bypass that guard for the current build.

Use `Ctrl+C` if you need to stop a running build before all phases complete.

## RELATED LINKS

- [Get-NovaProjectInfo](./Get-NovaProjectInfo.md)
- [Test-NovaBuild](./Test-NovaBuild.md)
- [Publish-NovaModule](./Publish-NovaModule.md)
- [Update-NovaModuleTool](./Update-NovaModuleTools.md)
