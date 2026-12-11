function Build-Module {
    [CmdletBinding()]
    param([pscustomobject]$ProjectInfo)

    $data = Get-NovaBuildProjectInfo -ProjectInfo $ProjectInfo
    Write-Verbose "Running NovaModuleTools Version: $( (Get-Command Invoke-NovaBuild).Version )"
    Write-Verbose 'Buidling module psm1 file'
    Test-ProjectSchema | Out-Null
    if ($data.PSObject.Properties['ExportProjectJsonSchema'] -and $data.ExportProjectJsonSchema) {
        Export-NovaProjectJsonSchema
    }

    $files = @(Get-ProjectScriptFile -ProjectInfo $data)
    Assert-NovaBuildSourceFileFound -ProjectInfo $data -ScriptFileList $files
    $content = Get-NovaModuleContent -ProjectInfo $data -ScriptFileList $files
    Write-NovaModuleRootFile -ModuleFilePath $data.ModuleFilePSM1 -Content $content
}

function Assert-NovaBuildSourceFileFound {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$ProjectInfo, [AllowEmptyCollection()][object[]]$ScriptFileList)

    $allSourceFiles = @(Get-ChildItem -Path $ProjectInfo.ClassesDir, $ProjectInfo.PublicDir, $ProjectInfo.PrivateDir -Filter '*.ps1' -File -Recurse -ErrorAction SilentlyContinue)
    if ($ScriptFileList.Count -eq 0 -and $allSourceFiles.Count -eq 0) {
        Stop-NovaOperation -Message 'No source files found to build. Add one or more scripts under src/public, src/private, or src/classes.' -ErrorId 'Nova.Environment.BuildSourceFilesNotFound' -Category ObjectNotFound -TargetObject 'src'
    }
}

function Get-NovaModuleContent {
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)]$ProjectInfo, [AllowEmptyCollection()][object[]]$ScriptFileList)

    $sb = [System.Text.StringBuilder]::new()
    Add-ProjectPreambleToModuleBuilder -Builder $sb -ProjectInfo $ProjectInfo
    foreach ($file in $ScriptFileList) {
        Add-ScriptFileContentToModuleBuilder -Builder $sb -ProjectInfo $ProjectInfo -File $file
    }

    return $sb.ToString()
}

function Write-NovaModuleRootFile {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$ModuleFilePath, [AllowEmptyString()][string]$Content)

    try {
        Set-Content -Path $ModuleFilePath -Value $Content -Encoding 'UTF8' # psm1 file
    } catch {
        Stop-NovaOperation -Message ('Failed to create psm1 file: {0}' -f $_.Exception.Message) -ErrorId 'Nova.Dependency.ModulePsm1CreationFailed' -Category OpenError -TargetObject $ModuleFilePath
    }
}
