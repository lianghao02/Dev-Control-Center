# UTF-8 Compatibility
[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [switch]$Execute,
    [string]$BundlePluginsDir = '',
    [string]$ConfigPath = '',
    [string]$ProfileRoot = '',
    [switch]$SkipPlugins,
    [switch]$SkipConfig
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'lib\bootstrap.ps1')
. (Join-Path $PSScriptRoot 'lib\agy-environment.ps1')

if (-not $Execute -and -not $CheckOnly) {
    $CheckOnly = $true
}

$homeRepo = Split-Path -Parent $PSScriptRoot
$profileRootPath = $ProfileRoot
if ([string]::IsNullOrWhiteSpace($profileRootPath)) {
    $profileRootPath = $env:USERPROFILE
}

$geminiConfigDir = Join-Path (Join-Path $profileRootPath '.gemini') 'config'
$installedPluginsDir = Join-Path $geminiConfigDir 'plugins'
$targetConfigPath = Join-Path $geminiConfigDir 'config.json'
$backupRoot = Join-Path (Join-Path $profileRootPath '.codex') 'bridge-backups'

$pluginManifestPath = Join-Path (Join-Path $homeRepo 'configs') 'agy-plugins.json'
$templateConfigPath = if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
    Join-Path (Join-Path $homeRepo 'configs') 'agy-config.template.json'
} else {
    $ConfigPath
}

if (-not (Test-Path -LiteralPath $pluginManifestPath -PathType Leaf)) {
    throw "找不到 AGY 外掛清單：$pluginManifestPath"
}
if (-not $SkipConfig -and -not (Test-Path -LiteralPath $templateConfigPath -PathType Leaf)) {
    throw "找不到 AGY 設定範本：$templateConfigPath"
}

$agyCli = Resolve-AgyCliPath
$isDefaultProfile = ([IO.Path]::GetFullPath($profileRootPath) -eq [IO.Path]::GetFullPath($env:USERPROFILE))
$canInvokeAgyCli = ($null -ne $agyCli) -and $isDefaultProfile

$pluginManifest = Read-JsonAsOrderedTable $pluginManifestPath
$authReminders = [System.Collections.Generic.List[object]]::new()
$bundleMissing = [System.Collections.Generic.List[string]]::new()

Write-Output '================================================='
Write-Output ' Antigravity (AGY) 外掛與環境設定同步'
Write-Output " 模式：$(if ($CheckOnly) { '唯讀檢查 (-CheckOnly)' } else { '正式套用 (-Execute)' })"
Write-Output " 目標設定目錄：$geminiConfigDir"
Write-Output '================================================='

if (-not $SkipPlugins) {
    $installedByCli = @{}
    if ($canInvokeAgyCli) {
        try {
            $rawList = & $agyCli plugin list --json 2>$null
            if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace(($rawList -join ''))) {
                $parsedList = ($rawList -join "`n") | ConvertFrom-Json
                foreach ($p in @($parsedList)) {
                    if ($p.name) {
                        $installedByCli[[string]$p.name] = $p
                    }
                }
            }
        } catch {
            Write-Warning "讀取 agy plugin list 失敗，改以目錄檢查：$($_.Exception.Message)"
        }
    }

    $tempCloneRoot = $null
    try {
        foreach ($plugin in @($pluginManifest['plugins'])) {
            $name = [string]$plugin['name']
            $sourceType = [string]$plugin['sourceType']
            $target = [string]$plugin['target']
            $requiresAuth = [bool]($plugin.Contains('requiresAuth') -and $plugin['requiresAuth'])
            if ($requiresAuth -or ($plugin.Contains('authHint') -and -not [string]::IsNullOrWhiteSpace([string]$plugin['authHint']))) {
                $authReminders.Add($plugin)
            }

            if ($sourceType -eq 'builtin') {
                Write-Output "Built-in flag: $name (由 config.json 控制)"
                continue
            }

            $pluginDir = Join-Path $installedPluginsDir $name
            $isInstalled = $installedByCli.ContainsKey($name) -or (Test-Path -LiteralPath $pluginDir -PathType Container)

            if ($isInstalled) {
                Write-Output "Current plugin: $name"
                continue
            }

            $bundleCandidate = if (-not [string]::IsNullOrWhiteSpace($BundlePluginsDir)) {
                Join-Path $BundlePluginsDir $name
            } else { '' }
            $hasBundleCopy = (-not [string]::IsNullOrWhiteSpace($bundleCandidate)) -and (Test-Path -LiteralPath $bundleCandidate -PathType Container)

            if ($CheckOnly) {
                if ($sourceType -eq 'bundle' -and -not $hasBundleCopy) {
                    Write-Output "Pending (需搭配本機匯出包): $name"
                    $bundleMissing.Add($name)
                } else {
                    Write-Output "Pending plugin: $name ($sourceType)"
                }
                continue
            }

            if ($hasBundleCopy) {
                if ($canInvokeAgyCli) {
                    Write-Output "Installing plugin from bundle: $name"
                    & $agyCli plugin install $bundleCandidate
                    if ($LASTEXITCODE -ne 0) { throw "安裝外掛失敗：$name ($bundleCandidate)" }
                } else {
                    New-Item -ItemType Directory -Path $installedPluginsDir -Force | Out-Null
                    Copy-Item -LiteralPath $bundleCandidate -Destination $pluginDir -Recurse -Force
                    Write-Output "Copied plugin from bundle: $name"
                }
                continue
            }

            if ($sourceType -eq 'marketplace') {
                if (-not $canInvokeAgyCli) {
                    throw "找不到 agy CLI（或處於隔離設定檔測試），無法從 Marketplace 安裝：$target"
                }
                Write-Output "Installing plugin from marketplace: $target"
                & $agyCli plugin install $target
                if ($LASTEXITCODE -ne 0) { throw "Marketplace 安裝失敗：$target" }
                continue
            }

            if ($sourceType -eq 'git') {
                if (-not $canInvokeAgyCli) {
                    throw "找不到 agy CLI，且未提供離線外掛備份，無法安裝 Git 外掛：$name"
                }
                if (-not $tempCloneRoot) {
                    $tempCloneRoot = Join-Path ([IO.Path]::GetTempPath()) ("agy-plugin-clone-" + [Guid]::NewGuid().ToString('N'))
                    New-Item -ItemType Directory -Path $tempCloneRoot -Force | Out-Null
                }
                $cloneDir = Join-Path $tempCloneRoot $name
                Write-Output "Cloning open-source plugin: $target"
                & git clone --depth 1 $target $cloneDir
                if ($LASTEXITCODE -ne 0) { throw "Git clone 外掛失敗：$target" }
                & $agyCli plugin install $cloneDir
                if ($LASTEXITCODE -ne 0) { throw "安裝 Git 外掛失敗：$name" }
                continue
            }

            if ($sourceType -eq 'bundle') {
                Write-Warning "跳過本地外掛 [$name]：未提供離線搬家包路徑（-BundlePluginsDir）。"
                $bundleMissing.Add($name)
            }
        }
    } finally {
        if ($tempCloneRoot -and (Test-Path -LiteralPath $tempCloneRoot)) {
            Remove-Item -LiteralPath $tempCloneRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

if (-not $SkipConfig) {
    $currentConfig = Read-JsonAsOrderedTable $targetConfigPath
    $templateConfig = Read-JsonAsOrderedTable $templateConfigPath
    $mergedConfig = Merge-AgyConfig -BaseConfig $currentConfig -TemplateConfig $templateConfig

    $currentJson = ($currentConfig | ConvertTo-Json -Depth 12)
    $mergedJson = ($mergedConfig | ConvertTo-Json -Depth 12)

    if ($currentJson -eq $mergedJson -and (Test-Path -LiteralPath $targetConfigPath -PathType Leaf)) {
        Write-Output "Current config: $targetConfigPath"
    } elseif ($CheckOnly) {
        Write-Output "Pending config merge: $targetConfigPath"
    } else {
        if (Test-Path -LiteralPath $targetConfigPath -PathType Leaf) {
            $backupSession = Join-Path $backupRoot ((Get-Date -Format 'yyyyMMdd-HHmmss') + '-agy-config')
            New-Item -ItemType Directory -Path $backupSession -Force | Out-Null
            Copy-Item -LiteralPath $targetConfigPath -Destination (Join-Path $backupSession 'config.json') -Force
            Write-Output "Backed up existing config to: $backupSession"
        }
        Write-OrderedTableAsJson -Path $targetConfigPath -Data $mergedConfig
        Write-Output "Synced config: $targetConfigPath"
    }
}

if ($bundleMissing.Count -gt 0) {
    Write-Output ''
    Write-Output "提醒：以下本地外掛無公開來源，請使用本機匯出搬家包搭配 -BundlePluginsDir 匯入：$($bundleMissing -join '、')"
}

if ($authReminders.Count -gt 0) {
    Write-Output ''
    Write-Output '新電腦需人工授權／登入項目（OAuth 憑證不納入自動同步）：'
    foreach ($item in $authReminders) {
        Write-Output "  - $($item['name'])：$($item['authHint'])"
    }
}
