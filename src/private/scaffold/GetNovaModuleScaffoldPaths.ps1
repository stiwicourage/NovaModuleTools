function Get-NovaModuleScaffoldLayout {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$ProjectName)

    $dirProject = Join-Path -Path $Path -ChildPath $ProjectName
    $dirSrc = Join-Path -Path $dirProject -ChildPath 'src'
    $layout = [ordered]@{Project = $dirProject; Src = $dirSrc}
    foreach ($name in 'Private', 'Public', 'Resources', 'Classes') {
        $layout[$name] = Join-Path -Path $dirSrc -ChildPath $name.ToLowerInvariant()
    }

    $layout.Tests = Join-Path -Path $dirProject -ChildPath 'tests'
    $layout.ProjectJsonFile = Join-Path -Path $dirProject -ChildPath 'project.json'
    return [pscustomobject]$layout
}
