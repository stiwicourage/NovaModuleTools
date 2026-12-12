function Add-NovaModuleProjectJsonAnswer {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$JsonData, [Parameter(Mandatory)][hashtable]$Answer)

    $JsonData.ProjectName = $Answer.ProjectName
    $JsonData.Description = $Answer.Description
    $JsonData.Version = $Answer.Version
    $JsonData.Manifest.Author = $Answer.Author
    $JsonData.Manifest.PowerShellHostVersion = $Answer.PowerShellHostVersion
    Add-NovaModuleProjectJsonSchema -JsonData $JsonData
}

function Add-NovaModuleProjectJsonSchema {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$JsonData)

    $moduleVersion = $ExecutionContext.SessionState.Module.Version
    if ($null -ne $moduleVersion) {
        $JsonData['$schema'] = "https://www.novamoduletools.com/schema/v$( $moduleVersion.Major )/project.json"
    }
}

function Add-NovaModuleProjectJsonNewModuleField {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Collections.IDictionary]$JsonData, [Parameter(Mandatory)][hashtable]$Answer)

    $JsonData.Manifest.GUID = (New-Guid).GUID
    if ($Answer.EnablePester -eq 'No') {
        $JsonData.Remove('Pester')
    }
}

function Write-NovaModuleProjectJson {
    [CmdletBinding()]
    param([Parameter(Mandatory)][hashtable]$Answer, [Parameter(Mandatory)][string]$ProjectJsonFile, [switch]$Example)

    $jsonData = Read-ProjectJsonData -ProjectJsonPath (Get-NovaModuleProjectTemplatePath -Example:$Example)
    Add-NovaModuleProjectJsonAnswer -JsonData $jsonData -Answer $Answer
    if (-not $Example) {
        Add-NovaModuleProjectJsonNewModuleField -JsonData $jsonData -Answer $Answer
    }

    Write-Verbose $jsonData
    Write-ProjectJsonData -ProjectJsonPath $ProjectJsonFile -Data $jsonData
}
