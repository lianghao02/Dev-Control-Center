# Antigravity (AGY) 環境脫敏、設定合併與 CLI 輔助函式；相容 PowerShell 5.1 與 PowerShell 7。

function Convert-PsObjectToOrderedTable {
    param([Parameter(Mandatory = $false)]$InputObject)

    if ($null -eq $InputObject) {
        return [ordered]@{}
    }
    if ($InputObject -is [System.Collections.IDictionary]) {
        $copy = [ordered]@{}
        foreach ($key in $InputObject.Keys) {
            $copy[$key] = Convert-PsObjectToOrderedTable $InputObject[$key]
        }
        return $copy
    }
    if ($InputObject -is [System.Collections.IEnumerable] -and -not ($InputObject -is [string])) {
        $list = [System.Collections.Generic.List[object]]::new()
        foreach ($item in $InputObject) {
            $list.Add((Convert-PsObjectToOrderedTable $item))
        }
        return ,$list.ToArray()
    }
    if ($InputObject -is [PSCustomObject]) {
        $table = [ordered]@{}
        foreach ($prop in $InputObject.PSObject.Properties) {
            $table[$prop.Name] = Convert-PsObjectToOrderedTable $prop.Value
        }
        return $table
    }
    return $InputObject
}

function Read-JsonAsOrderedTable {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return [ordered]@{}
    }
    $raw = [IO.File]::ReadAllText($Path, [Text.UTF8Encoding]::new($false))
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return [ordered]@{}
    }
    $parsed = $raw | ConvertFrom-Json
    return (Convert-PsObjectToOrderedTable $parsed)
}

function Write-OrderedTableAsJson {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)]$Data
    )

    $parent = Split-Path -Parent $Path
    if (-not [string]::IsNullOrWhiteSpace($parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $json = ($Data | ConvertTo-Json -Depth 12) + "`n"
    [IO.File]::WriteAllText($Path, $json, [Text.UTF8Encoding]::new($false))
}

function Test-IsMachineSpecificPermissionEntry {
    param([Parameter(Mandatory = $true)][string]$Entry)

    # 過濾包含固定磁碟路徑（含 D:\、引號或參數內路徑）、UNC 路徑或個人家目錄的權限規則
    if ($Entry -match '(?i)(?<![A-Za-z0-9])[A-Za-z]:[\\/]') { return $true }
    if ($Entry -match '\\\\[^\\\s"'']+[\\/]') { return $true }
    if ($Entry -match '(?i)(?:^|[\s"''(=:])/(?:Users|home)/[^/\s"'')]+/') { return $true }
    return $false
}

function Get-SanitizedAgyConfig {
    param([Parameter(Mandatory = $true)]$SourceConfig)

    $source = Convert-PsObjectToOrderedTable $SourceConfig
    $clean = [ordered]@{}

    if ($source.Contains('plugins') -and ($source['plugins'] -is [System.Collections.IDictionary])) {
        $cleanPlugins = [ordered]@{}
        foreach ($pluginName in ($source['plugins'].Keys | Sort-Object)) {
            $entry = $source['plugins'][$pluginName]
            if ($entry -is [System.Collections.IDictionary] -and $entry.Contains('enabled')) {
                $cleanPlugins[$pluginName] = [ordered]@{ enabled = [bool]$entry['enabled'] }
            }
        }
        if ($cleanPlugins.Count -gt 0) {
            $clean['plugins'] = $cleanPlugins
        }
    }

    if ($source.Contains('sidecars') -and ($source['sidecars'] -is [System.Collections.IDictionary])) {
        $cleanSidecars = [ordered]@{}
        foreach ($scName in ($source['sidecars'].Keys | Sort-Object)) {
            $scEntry = Convert-PsObjectToOrderedTable $source['sidecars'][$scName]
            if ($scEntry -is [System.Collections.IDictionary] -and $scEntry.Contains('projectId')) {
                $scEntry.Remove('projectId')
            }
            $cleanSidecars[$scName] = $scEntry
        }
        if ($cleanSidecars.Count -gt 0) {
            $clean['sidecars'] = $cleanSidecars
        }
    }

    if ($source.Contains('userSettings') -and ($source['userSettings'] -is [System.Collections.IDictionary])) {
        $cleanSettings = [ordered]@{}
        foreach ($key in ($source['userSettings'].Keys | Sort-Object)) {
            if ($key -eq 'remoteControlHostname') { continue }
            if ($key -eq 'remoteControlEnabled') {
                $cleanSettings[$key] = $false
                continue
            }
            if ($key -eq 'globalPermissionGrants' -and ($source['userSettings'][$key] -is [System.Collections.IDictionary])) {
                $grants = Convert-PsObjectToOrderedTable $source['userSettings'][$key]
                if ($grants.Contains('allow')) {
                    $filteredAllow = [System.Collections.Generic.List[string]]::new()
                    foreach ($rule in @($grants['allow'])) {
                        $ruleStr = [string]$rule
                        if (-not [string]::IsNullOrWhiteSpace($ruleStr) -and -not (Test-IsMachineSpecificPermissionEntry $ruleStr)) {
                            $filteredAllow.Add($ruleStr)
                        }
                    }
                    $grants['allow'] = @($filteredAllow.ToArray())
                }
                $cleanSettings[$key] = $grants
                continue
            }
            $cleanSettings[$key] = Convert-PsObjectToOrderedTable $source['userSettings'][$key]
        }
        if ($cleanSettings.Count -gt 0) {
            $clean['userSettings'] = $cleanSettings
        }
    }

    return $clean
}

function Merge-AgyConfig {
    param(
        [Parameter(Mandatory = $true)]$BaseConfig,
        [Parameter(Mandatory = $true)]$TemplateConfig
    )

    $merged = Convert-PsObjectToOrderedTable $BaseConfig
    $template = Get-SanitizedAgyConfig $TemplateConfig

    # 1. plugins：保留既有目標電腦的 installedFrom / installProvenance，僅補入缺少的 enabled 旗標
    if ($template.Contains('plugins')) {
        if (-not $merged.Contains('plugins') -or -not ($merged['plugins'] -is [System.Collections.IDictionary])) {
            $merged['plugins'] = [ordered]@{}
        }
        foreach ($pName in $template['plugins'].Keys) {
            if (-not $merged['plugins'].Contains($pName)) {
                $merged['plugins'][$pName] = Convert-PsObjectToOrderedTable $template['plugins'][$pName]
            } elseif ($merged['plugins'][$pName] -is [System.Collections.IDictionary]) {
                if (-not $merged['plugins'][$pName].Contains('enabled') -and $template['plugins'][$pName].Contains('enabled')) {
                    $merged['plugins'][$pName]['enabled'] = [bool]$template['plugins'][$pName]['enabled']
                }
            }
        }
    }

    # 2. sidecars：補入缺少的 sidecar 權限
    if ($template.Contains('sidecars')) {
        if (-not $merged.Contains('sidecars') -or -not ($merged['sidecars'] -is [System.Collections.IDictionary])) {
            $merged['sidecars'] = [ordered]@{}
        }
        foreach ($scName in $template['sidecars'].Keys) {
            if (-not $merged['sidecars'].Contains($scName)) {
                $merged['sidecars'][$scName] = Convert-PsObjectToOrderedTable $template['sidecars'][$scName]
            }
        }
    }

    # 3. userSettings：套用可攜偏好設定，但保留目標電腦本身的 remoteControl*、既有安全開關與合併 allow 白名單
    $securityPreserveKeys = @(
        'enableTerminalSandbox',
        'sandboxEnabledAtV2Migration',
        'nonWorkspaceFileAccessPolicy',
        'permissionPreset',
        'autoExecutionPolicy',
        'artifactReviewMode',
        'browserJsExecutionPolicy'
    )
    if ($template.Contains('userSettings')) {
        if (-not $merged.Contains('userSettings') -or -not ($merged['userSettings'] -is [System.Collections.IDictionary])) {
            $merged['userSettings'] = [ordered]@{}
        }
        foreach ($sKey in $template['userSettings'].Keys) {
            if ($sKey -in @('remoteControlEnabled', 'remoteControlHostname') -or $sKey -in $securityPreserveKeys) {
                if (-not $merged['userSettings'].Contains($sKey)) {
                    $merged['userSettings'][$sKey] = Convert-PsObjectToOrderedTable $template['userSettings'][$sKey]
                }
                continue
            }
            if ($sKey -eq 'globalPermissionGrants' -and ($template['userSettings'][$sKey] -is [System.Collections.IDictionary])) {
                if (-not $merged['userSettings'].Contains('globalPermissionGrants') -or -not ($merged['userSettings']['globalPermissionGrants'] -is [System.Collections.IDictionary])) {
                    $merged['userSettings']['globalPermissionGrants'] = [ordered]@{}
                }
                $existingAllow = [System.Collections.Generic.List[string]]::new()
                if ($merged['userSettings']['globalPermissionGrants'].Contains('allow')) {
                    foreach ($item in @($merged['userSettings']['globalPermissionGrants']['allow'])) {
                        $s = [string]$item
                        if (-not [string]::IsNullOrWhiteSpace($s) -and -not $existingAllow.Contains($s)) {
                            $existingAllow.Add($s)
                        }
                    }
                }
                if ($template['userSettings'][$sKey].Contains('allow')) {
                    foreach ($item in @($template['userSettings'][$sKey]['allow'])) {
                        $s = [string]$item
                        if (-not [string]::IsNullOrWhiteSpace($s) -and -not $existingAllow.Contains($s)) {
                            $existingAllow.Add($s)
                        }
                    }
                }
                $merged['userSettings']['globalPermissionGrants']['allow'] = @($existingAllow.ToArray())
                continue
            }
            $merged['userSettings'][$sKey] = Convert-PsObjectToOrderedTable $template['userSettings'][$sKey]
        }
    }

    return $merged
}

function Resolve-AgyCliPath {
    $cmd = Get-Command 'agy.exe', 'agy' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }

    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\bin\agy.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\agy.exe'),
        (Join-Path $env:ProgramFiles 'Antigravity\bin\agy.exe')
    )
    foreach ($candidate in $candidates) {
        if (-not [string]::IsNullOrWhiteSpace($candidate) -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return $candidate
        }
    }
    return $null
}
