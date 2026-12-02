# UTF-8 Compatibility
[CmdletBinding()]
param(
    [string]$OutputDir = '',
    [string]$ProfileRoot = '',
    [switch]$IncludeAllPlugins,
    [switch]$IncludeConversations,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'lib\bootstrap.ps1')
. (Join-Path $PSScriptRoot 'lib\agy-environment.ps1')

$homeRepo = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($ProfileRoot)) {
    $ProfileRoot = $env:USERPROFILE
}
if ([string]::IsNullOrWhiteSpace($OutputDir)) {
    $OutputDir = Join-Path $homeRepo 'exports'
}

$geminiRoot = Join-Path $ProfileRoot '.gemini'
$geminiConfigDir = Join-Path $geminiRoot 'config'
$installedPluginsDir = Join-Path $geminiConfigDir 'plugins'
$liveConfigPath = Join-Path $geminiConfigDir 'config.json'
$pluginManifestPath = Join-Path (Join-Path $homeRepo 'configs') 'agy-plugins.json'
$templateFallbackPath = Join-Path (Join-Path $homeRepo 'configs') 'agy-config.template.json'

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$bundleZipPath = Join-Path $OutputDir "agy-portable-bundle-$stamp.zip"
$stagingRoot = Join-Path ([IO.Path]::GetTempPath()) ("agy-bundle-stage-" + [Guid]::NewGuid().ToString('N'))

try {
    New-Item -ItemType Directory -Path $stagingRoot -Force | Out-Null
    $stageConfigDir = Join-Path $stagingRoot 'config'
    $stagePluginsDir = Join-Path $stagingRoot 'plugins'
    New-Item -ItemType Directory -Path $stageConfigDir, $stagePluginsDir -Force | Out-Null

    # 1. 脫敏匯出目前 config.json（若不存在則退回中央範本）
    $sourceConfig = if (Test-Path -LiteralPath $liveConfigPath -PathType Leaf) {
        Read-JsonAsOrderedTable $liveConfigPath
    } elseif (Test-Path -LiteralPath $templateFallbackPath -PathType Leaf) {
        Read-JsonAsOrderedTable $templateFallbackPath
    } else {
        throw '找不到本機 config.json 與中央設定範本。'
    }
    $sanitizedConfig = Get-SanitizedAgyConfig $sourceConfig
    $sanitizedOutPath = Join-Path $stageConfigDir 'agy-config.sanitized.json'
    Write-OrderedTableAsJson -Path $sanitizedOutPath -Data $sanitizedConfig

    # 2. 匯出無公開 Marketplace 來源的本地／開源外掛（略過含舊電腦路徑的 install_meta.json）
    $marketplaceSet = @{}
    if (Test-Path -LiteralPath $pluginManifestPath -PathType Leaf) {
        $manifest = Read-JsonAsOrderedTable $pluginManifestPath
        foreach ($entry in @($manifest['plugins'])) {
            if ([string]$entry['sourceType'] -eq 'marketplace') {
                $marketplaceSet[[string]$entry['name']] = $true
            }
        }
    }

    $exportedPlugins = [System.Collections.Generic.List[string]]::new()
    if (Test-Path -LiteralPath $installedPluginsDir -PathType Container) {
        foreach ($dir in Get-ChildItem -LiteralPath $installedPluginsDir -Directory) {
            if (-not $IncludeAllPlugins -and $marketplaceSet.ContainsKey($dir.Name)) {
                continue
            }
            $dstPlugin = Join-Path $stagePluginsDir $dir.Name
            Copy-Item -LiteralPath $dir.FullName -Destination $dstPlugin -Recurse -Force
            $metaFile = Join-Path $dstPlugin 'install_meta.json'
            if (Test-Path -LiteralPath $metaFile -PathType Leaf) {
                Remove-Item -LiteralPath $metaFile -Force
            }
            $exportedPlugins.Add($dir.Name)
        }
    }

    # 3. 產生新電腦一鍵開工 PowerShell 與薄 BAT 啟動器
    $bootstrapPs1 = @'
[CmdletBinding()]
param(
    [string]$WorkspaceRoot = '',
    [string]$ControlCenterRepoUrl = 'https://github.com/lianghao02/Dev-Control-Center.git',
    [switch]$CheckOnly,
    [switch]$RestoreConversations
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

try {
    [Console]::InputEncoding = [System.Text.Encoding]::UTF8
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $global:OutputEncoding = [System.Text.Encoding]::UTF8
} catch {}

Write-Host '=================================================' -ForegroundColor Cyan
Write-Host ' Antigravity (AGY) 新電腦一鍵環境還原' -ForegroundColor Cyan
Write-Host '=================================================' -ForegroundColor Cyan

# 1. 前置工具檢查
$missingTools = [System.Collections.Generic.List[string]]::new()
foreach ($tool in @('git', 'node', 'python')) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        $missingTools.Add($tool)
    }
}
$hasAgy = $null -ne (Get-Command 'agy.exe', 'agy' -ErrorAction SilentlyContinue | Select-Object -First 1)
if (-not $hasAgy) {
    Write-Warning '尚未偵測到 agy CLI，請確認已安裝 Antigravity 並將 agy 加入 PATH。'
}
if ($missingTools.Count -gt 0) {
    Write-Host ''
    Write-Host "缺少必要工具：$($missingTools -join '、')" -ForegroundColor Yellow
    Write-Host '可用 winget 安裝後重試，例如：' -ForegroundColor Yellow
    Write-Host '  winget install Git.Git OpenJS.NodeJS.LTS Python.Python.3.13' -ForegroundColor Gray
    throw '前置基礎工具未齊全，已停止執行。'
}

# 2. 決定工作區目錄
if ([string]::IsNullOrWhiteSpace($WorkspaceRoot)) {
    $defaultRoot = 'C:\Development\GitHub'
    $inputRoot = Read-Host "請輸入專案存放資料夾 (直接按 Enter 使用預設 $defaultRoot)"
    $WorkspaceRoot = if ([string]::IsNullOrWhiteSpace($inputRoot)) { $defaultRoot } else { $inputRoot.Trim() }
}
New-Item -ItemType Directory -Path $WorkspaceRoot -Force | Out-Null

$hubDir = Join-Path $WorkspaceRoot '00_Dev-Control-Center'
$hubScript = Join-Path (Join-Path $hubDir 'scripts') 'dev-hub.ps1'

if (-not (Test-Path -LiteralPath $hubDir -PathType Container)) {
    Write-Host "正在從 GitHub 取得開發中樞：$ControlCenterRepoUrl" -ForegroundColor Cyan
    & git clone $ControlCenterRepoUrl $hubDir
    if ($LASTEXITCODE -ne 0) { throw 'git clone 00_Dev-Control-Center 失敗。' }
} else {
    Write-Host "已存在中樞目錄：$hubDir" -ForegroundColor Gray
}

$psExe = if (Get-Command 'pwsh.exe' -ErrorAction SilentlyContinue) { 'pwsh.exe' } else { 'powershell.exe' }

if ($CheckOnly) {
    & $psExe -NoProfile -ExecutionPolicy Bypass -File $hubScript -Action QuickScan
    & $psExe -NoProfile -ExecutionPolicy Bypass -File $hubScript -Action AgentCheck
    & $psExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path (Join-Path $hubDir 'scripts') 'sync_agy_environment.ps1') -CheckOnly -BundlePluginsDir (Join-Path $PSScriptRoot 'plugins') -ConfigPath (Join-Path (Join-Path $PSScriptRoot 'config') 'agy-config.sanitized.json')
    exit 0
}

Write-Host ''
Write-Host '>> 步驟 1/3：同步 GitHub 開發專案 (SafeSync)...' -ForegroundColor Cyan
& $psExe -NoProfile -ExecutionPolicy Bypass -File $hubScript -Action SafeSync
if ($LASTEXITCODE -ne 0) { throw 'SafeSync 執行失敗。' }

Write-Host ''
Write-Host '>> 步驟 2/3：部署全域憲法、16 套 Skills 與共用 MCP (AgentSync)...' -ForegroundColor Cyan
& $psExe -NoProfile -ExecutionPolicy Bypass -File $hubScript -Action AgentSync
if ($LASTEXITCODE -ne 0) { throw 'AgentSync 執行失敗。' }

Write-Host ''
Write-Host '>> 步驟 3/3：安裝 AGY 外掛並套用脫敏設定檔...' -ForegroundColor Cyan
$agySyncScript = Join-Path (Join-Path $hubDir 'scripts') 'sync_agy_environment.ps1'
& $psExe -NoProfile -ExecutionPolicy Bypass -File $agySyncScript -Execute -BundlePluginsDir (Join-Path $PSScriptRoot 'plugins') -ConfigPath (Join-Path (Join-Path $PSScriptRoot 'config') 'agy-config.sanitized.json')
if ($LASTEXITCODE -ne 0) { throw 'AGY 外掛與設定同步失敗。' }

if ($RestoreConversations) {
    $convZip = Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'agy-conversations-*.zip' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($convZip) {
        if (Get-Process -Name 'Antigravity' -ErrorAction SilentlyContinue) {
            throw '偵測到 Antigravity 正在執行，請先完全關閉後再還原對話紀錄資料庫。'
        }
        $agyDataDir = Join-Path (Join-Path $env:USERPROFILE '.gemini') 'antigravity'
        New-Item -ItemType Directory -Path $agyDataDir -Force | Out-Null
        $longZipScript = Join-Path $hubDir 'scripts\lib\longpath_zip.py'
        if (Test-Path -LiteralPath $longZipScript -PathType Leaf) {
            & python $longZipScript unpack $convZip.FullName $agyDataDir
            if ($LASTEXITCODE -ne 0) { throw '還原對話紀錄壓縮包失敗。' }
        } else {
            Expand-Archive -LiteralPath $convZip.FullName -DestinationPath $agyDataDir -Force
        }
        Write-Host "已還原對話紀錄壓縮包：$($convZip.Name) -> $agyDataDir" -ForegroundColor Green
    } else {
        Write-Warning "同目錄未找到 agy-conversations-*.zip，略過對話紀錄還原。"
    }
}

Write-Host ''
Write-Host '=================================================' -ForegroundColor Green
Write-Host ' 新電腦 AGY 環境已就緒！' -ForegroundColor Green
Write-Host ' 最後請開啟 Antigravity，在 Plugins Manager 手動登入需 OAuth 授權的外掛：' -ForegroundColor Yellow
Write-Host '   gcalendar / gdocs / gdrive / gsheets / gslides / firebase' -ForegroundColor Yellow
Write-Host '=================================================' -ForegroundColor Green
'@
    [IO.File]::WriteAllText((Join-Path $stagingRoot '新電腦一鍵安裝.ps1'), $bootstrapPs1, [Text.UTF8Encoding]::new($true))

    $bootstrapBat = @(
        '@echo off',
        'chcp 65001 >nul',
        'where.exe pwsh.exe >nul 2>nul && (pwsh.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0新電腦一鍵安裝.ps1" %* & goto :done)',
        'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0新電腦一鍵安裝.ps1" %*',
        ':done',
        'pause'
    ) -join "`r`n"
    [IO.File]::WriteAllText((Join-Path $stagingRoot '0_新電腦一鍵安裝.bat'), $bootstrapBat + "`r`n", [Text.UTF8Encoding]::new($false))

    if (Test-Path -LiteralPath $bundleZipPath) { Remove-Item -LiteralPath $bundleZipPath -Force }
    Compress-Archive -Path (Join-Path $stagingRoot '*') -DestinationPath $bundleZipPath -CompressionLevel Optimal

    Write-Output "已匯出輕量 AGY 搬家包：$bundleZipPath"
    Write-Output "內含脫敏設定檔與外掛（共 $($exportedPlugins.Count) 個）：$($exportedPlugins -join '、')"
} finally {
    if (Test-Path -LiteralPath $stagingRoot) {
        Remove-Item -LiteralPath $stagingRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if ($IncludeConversations) {
    $agyDataDir = Join-Path $geminiRoot 'antigravity'
    if (-not (Test-Path -LiteralPath $agyDataDir -PathType Container)) {
        throw "找不到 Antigravity 資料目錄：$agyDataDir"
    }
    if (-not $Force -and (Get-Process -Name 'Antigravity' -ErrorAction SilentlyContinue)) {
        throw '偵測到 Antigravity 正在執行中；為避免 SQLite (-wal) 檔案鎖定或損毀，請先關閉 Antigravity 再執行 -IncludeConversations（或明確指定 -Force）。'
    }

    $convZipPath = Join-Path $OutputDir "agy-conversations-$stamp.zip"
    $convTargetNames = @()
    $convTargets = @()
    foreach ($name in @('conversations', 'brain', 'annotations', 'implicit', 'knowledge', 'conversation_summaries.db', 'conversation_summaries.db-shm', 'conversation_summaries.db-wal')) {
        $p = Join-Path $agyDataDir $name
        if (Test-Path -LiteralPath $p) {
            $convTargetNames += $name
            $convTargets += $p
        }
    }
    if ($convTargets.Count -eq 0) {
        throw '沒有找到可備份的對話紀錄檔案。'
    }
    if (Test-Path -LiteralPath $convZipPath) { Remove-Item -LiteralPath $convZipPath -Force }
    $longZipScript = Join-Path $homeRepo 'scripts\lib\longpath_zip.py'
    $pythonCmd = Get-Command 'python' -ErrorAction SilentlyContinue
    if ($null -ne $pythonCmd -and (Test-Path -LiteralPath $longZipScript -PathType Leaf)) {
        & $pythonCmd.Source $longZipScript pack $agyDataDir $convZipPath @convTargetNames
        if ($LASTEXITCODE -ne 0) {
            throw '對話紀錄長路徑封存失敗。'
        }
    } else {
        Compress-Archive -Path $convTargets -DestinationPath $convZipPath -CompressionLevel Fastest
    }
    $mb = [math]::Round((Get-Item -LiteralPath $convZipPath).Length / 1MB, 2)
    Write-Output "已匯出對話紀錄冷備份包：$convZipPath ($mb MB)"
}
