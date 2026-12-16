# UTF-8 Compatibility
[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [switch]$Force,
    [switch]$PruneBackups,
    [switch]$Execute,
    [switch]$SkipMcpConfig,
    [switch]$SkipHooksConfig
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'lib\bootstrap.ps1')
. (Join-Path $PSScriptRoot 'lib\skill-deployment.ps1')

if (-not $Execute -and -not $Force -and -not $CheckOnly) {
    $CheckOnly = $true
}

$homeRepo = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($homeRepo)) {
    throw '無法從腳本位置判定控制中心專案根目錄。'
}
$githubRoot = Split-Path -Parent $homeRepo
$codexHome = Join-Path $env:USERPROFILE '.codex'
$antigravityHome = Join-Path $env:USERPROFILE '.gemini\config'
$manifestPath = Join-Path $codexHome 'antigravity-bridge.json'
$skillPlan = Get-SkillDeploymentPlan $homeRepo $env:USERPROFILE

function Normalize-ManagedPath([string]$PathValue) {
    if ([string]::IsNullOrWhiteSpace($PathValue)) {
        throw '受管路徑不可為空白。'
    }
    $full = [IO.Path]::GetFullPath($PathValue).TrimEnd('\', '/')
    if ($full -match '^[a-z]:') {
        $full = $full.Substring(0, 1).ToUpperInvariant() + $full.Substring(1)
    }
    return $full
}

function Format-HomeRepoToken([string]$RepoPath) {
    return (Normalize-ManagedPath $RepoPath).Replace('\', '/')
}

function Get-TextHash([string]$Content) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($Content)
    $stream = [IO.MemoryStream]::new($bytes)
    try { return (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
    finally { $stream.Dispose() }
}

function Get-BackupDirectory([string]$Target) {
    $backupSession = Get-Date -Format 'yyyyMMdd-HHmmss'
    $targetLabel = [regex]::Replace($Target.TrimEnd([char[]]('\', '/')), '[^A-Za-z0-9._-]', '_').Trim('_')
    if ([string]::IsNullOrWhiteSpace($targetLabel)) {
        $targetLabel = 'managed-item'
    }
    return Join-Path $codexHome (Join-Path (Join-Path 'bridge-backups' $backupSession) $targetLabel)
}

function Sync-ManagedItem([string]$Source, [string]$Target, [hashtable]$Old, [hashtable]$New, [object]$Content = $null) {
    if ($null -eq $Content -and -not (Test-Path -LiteralPath $Source)) { throw "Source does not exist: $Source" }
    $Target = Normalize-ManagedPath $Target
    $sourceHash = if ($null -eq $Content) { Get-TreeHash $Source } else { Get-TextHash $Content }
    $targetHash = if (Test-Path -LiteralPath $Target) { Get-TreeHash $Target } else { $null }
    $knownHash = if ($Old.ContainsKey($Target)) { $Old[$Target] } else { $null }

    if ($targetHash -eq $sourceHash) {
        $New[$Target] = $sourceHash
        return [PSCustomObject]@{ Changed = $false; ManifestDirty = ($knownHash -ne $sourceHash); Message = "Current: $Target" }
    }

    $isEmptyFile = $false
    if ($targetHash -and (Test-Path -LiteralPath $Target -PathType Leaf)) {
        $targetItem = Get-Item -LiteralPath $Target
        if ($targetItem.Length -eq 0) {
            $isEmptyFile = $true
        }
    }

    if ($CheckOnly) {
        if ($targetHash -and -not $knownHash -and -not $isEmptyFile) {
            Write-Warning "Unmanaged (未受管項目，正式同步需 -Force): $Target"
            return [PSCustomObject]@{ Changed = $false; ManifestDirty = $false; Message = '' }
        }
        if ($targetHash -and $knownHash -and $targetHash -ne $knownHash) {
            Write-Warning "Modified (曾被修改，正式同步需 -Force): $Target"
            return [PSCustomObject]@{ Changed = $false; ManifestDirty = $false; Message = '' }
        }
        return [PSCustomObject]@{ Changed = $false; ManifestDirty = $false; Message = "Pending: $Target" }
    }

    if ($targetHash -and -not $knownHash -and -not $isEmptyFile -and -not $Force) {
        throw "Target exists but is not managed; refusing overwrite: $Target"
    }
    if ($targetHash -and $knownHash -and $targetHash -ne $knownHash -and -not $Force) {
        throw "Target was modified after deployment; refusing overwrite: $Target"
    }

    New-Item -ItemType Directory -Path (Split-Path -Parent $Target) -Force | Out-Null
    if (Test-Path -LiteralPath $Target) {
        $backup = Get-BackupDirectory $Target
        New-Item -ItemType Directory -Path $backup -Force | Out-Null
        Copy-Item -LiteralPath $Target -Destination $backup -Recurse -Force
        $fullTarget = Normalize-ManagedPath $Target
        $allowedFiles = @((Normalize-ManagedPath (Join-Path $codexHome 'AGENTS.md')), (Normalize-ManagedPath (Join-Path $antigravityHome 'AGENTS.md')), (Normalize-ManagedPath (Join-Path $antigravityHome 'mcp_config.json')), (Normalize-ManagedPath (Join-Path $antigravityHome 'hooks.json')))
        $safeSkillTarget = $false
        foreach ($allowedRoot in $skillPlan.Roots.Values) {
            $normRoot = Normalize-ManagedPath $allowedRoot
            if ((Split-Path -Parent $fullTarget) -ieq $normRoot) { $safeSkillTarget = $true }
        }
        if ($fullTarget -notin $allowedFiles -and -not $safeSkillTarget) { throw "拒絕移除未受管路徑：$fullTarget" }
        Remove-Item -LiteralPath $fullTarget -Recurse -Force
    }
    if ($null -eq $Content) {
        Copy-Item -LiteralPath $Source -Destination $Target -Recurse -Force
    } else {
        [IO.File]::WriteAllText($Target, $Content, [Text.UTF8Encoding]::new($false))
    }
    $New[$Target] = $sourceHash
    return [PSCustomObject]@{ Changed = $true; ManifestDirty = $true; Message = "Synced: $Target" }
}

$syncMutex = $null
$hasMutex = $false
if (-not $CheckOnly) {
    $profileHash = (Get-TextHash ([IO.Path]::GetFullPath($env:USERPROFILE).ToLowerInvariant())).Substring(0, 16)
    $syncMutex = [System.Threading.Mutex]::new($false, "Local\DevControlCenter-SyncCodex-$profileHash")
    try {
        $hasMutex = $syncMutex.WaitOne(60000)
    } catch [System.Threading.AbandonedMutexException] {
        $hasMutex = $true
    }
    if (-not $hasMutex) {
        throw '無法取得同步鎖定（可能有另一組同步正在執行），請稍後再試。'
    }
}

try {
    $old = @{}
    if (Test-Path -LiteralPath $manifestPath) {
        $saved = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($item in $saved.items) {
            if ([string]::IsNullOrWhiteSpace([string]$item.target)) { continue }
            $normKey = Normalize-ManagedPath ([string]$item.target)
            $old[$normKey] = [string]$item.hash
        }
    }
    $new = @{}
    # 選擇性同步仍保留其他既有受管項目的雜湊。
    foreach ($target in $old.Keys) { $new[$target] = $old[$target] }
    $items = @(
        @{ Source = Join-Path $homeRepo 'configs\AGENTS.md'; Target = Join-Path $codexHome 'AGENTS.md' },
        @{ Source = Join-Path $homeRepo 'configs\AGENTS.md'; Target = Join-Path $antigravityHome 'AGENTS.md' }
    )
    $mcpConfigSrc = Join-Path $homeRepo 'configs\mcp_config.json'
    if (-not $SkipMcpConfig -and (Test-Path -LiteralPath $mcpConfigSrc -PathType Leaf)) {
        $mcpConfigContent = Get-Content -LiteralPath $mcpConfigSrc -Raw -Encoding UTF8
        if ($mcpConfigContent -notmatch '__HOME_REPO__') {
            throw "MCP 設定缺少 __HOME_REPO__ 路徑權杖：$mcpConfigSrc"
        }
        $resolvedHomeRepo = Format-HomeRepoToken $homeRepo
        $mcpConfigContent = $mcpConfigContent.Replace('__HOME_REPO__', $resolvedHomeRepo)
        $items += @{ Source = $mcpConfigSrc; Target = Join-Path $antigravityHome 'mcp_config.json'; Content = $mcpConfigContent }
    }
    $hooksConfigSrc = Join-Path $homeRepo 'configs\hooks.json'
    if (-not $SkipHooksConfig -and (Test-Path -LiteralPath $hooksConfigSrc -PathType Leaf)) {
        $hooksConfigContent = Get-Content -LiteralPath $hooksConfigSrc -Raw -Encoding UTF8
        if ($hooksConfigContent -notmatch '__HOME_REPO__') {
            throw "Hooks 設定缺少 __HOME_REPO__ 路徑權杖：$hooksConfigSrc"
        }
        $resolvedHomeRepo = Format-HomeRepoToken $homeRepo
        $hooksConfigContent = $hooksConfigContent.Replace('__HOME_REPO__', $resolvedHomeRepo)
        $items += @{ Source = $hooksConfigSrc; Target = Join-Path $antigravityHome 'hooks.json'; Content = $hooksConfigContent }
    }
    $items += $skillPlan.Items
    $availableConfigSkillDirs = Get-ChildItem -LiteralPath (Join-Path $homeRepo 'configs\skills') -Directory -ErrorAction SilentlyContinue
    $availableRootSkillDirs = Get-ChildItem -LiteralPath (Join-Path $homeRepo 'skills') -Directory -ErrorAction SilentlyContinue
    $allSkillDirs = @($availableConfigSkillDirs) + @($availableRootSkillDirs)
    foreach ($dir in $allSkillDirs) {
        if (-not $skillPlan.Assigned.ContainsKey($dir.Name)) {
            Write-Warning "發現未分流的 Skill 目錄 [$($dir.Name)]，未包含於 configs\skills-manifest.json 中。"
        }
    }

    $manifestDirty = $false
    try {
        $activeTargets = @{}
        foreach ($item in $items) {
            $normTarget = Normalize-ManagedPath $item.Target
            $activeTargets[$normTarget] = $true
            $content = if ($item.ContainsKey('Content')) { $item['Content'] } else { $null }
            $syncResult = Sync-ManagedItem $item.Source $normTarget $old $new $content
            if (-not [string]::IsNullOrWhiteSpace($syncResult.Message)) {
                Write-Output $syncResult.Message
            }
            if ($syncResult.Changed -or $syncResult.ManifestDirty) { $manifestDirty = $true }
        }

        # 安全清理已從 skills-manifest.json 下架的受管 Skill 第一層子目錄（保留本機修改與符號連結保護）
        $normalizedSkillRoots = @($skillPlan.Roots.Values | ForEach-Object { Normalize-ManagedPath $_ })
        foreach ($oldTarget in @($old.Keys)) {
            $normOldTarget = Normalize-ManagedPath $oldTarget
            if ($activeTargets.ContainsKey($normOldTarget)) { continue }
            $parentDir = Split-Path -Parent $normOldTarget
            $isDirectSkillChild = $false
            foreach ($normRoot in $normalizedSkillRoots) {
                if ($parentDir -ieq $normRoot) {
                    $isDirectSkillChild = $true
                    break
                }
            }
            if (-not $isDirectSkillChild) { continue }
            if (Test-Path -LiteralPath $normOldTarget) {
                $targetInfo = Get-Item -LiteralPath $normOldTarget -Force
                if (($targetInfo.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                    Write-Warning "Refusing to prune ReparsePoint/symlink (符號連結已略過): $normOldTarget"
                    continue
                }
                $currentHash = Get-TreeHash $normOldTarget
                $expectedOldHash = $old[$oldTarget]
                if ($expectedOldHash -and $currentHash -ne $expectedOldHash -and -not $Force) {
                    if ($CheckOnly) {
                        Write-Warning "ModifiedRemovedSkill (已下架但本機曾修改，正式清理需 -Force): $normOldTarget"
                    } else {
                        Write-Warning "ModifiedRemovedSkill (已下架但本機曾修改，未帶 -Force 已保留): $normOldTarget"
                    }
                    continue
                }
                if ($CheckOnly) {
                    Write-Output "PrunePending: $normOldTarget"
                } else {
                    $backup = Get-BackupDirectory $normOldTarget
                    New-Item -ItemType Directory -Path $backup -Force | Out-Null
                    Copy-Item -LiteralPath $normOldTarget -Destination $backup -Recurse -Force
                    Remove-Item -LiteralPath $normOldTarget -Recurse -Force
                    $new.Remove($oldTarget)
                    $manifestDirty = $true
                    Write-Output "Pruned: $normOldTarget"
                }
            } elseif (-not $CheckOnly) {
                $new.Remove($oldTarget)
                $manifestDirty = $true
            }
        }

        if (-not $CheckOnly -and $PruneBackups) {
            $backupBase = Join-Path $codexHome 'bridge-backups'
            if (Test-Path -LiteralPath $backupBase) {
                $oldBackups = Get-ChildItem -LiteralPath $backupBase -Directory | Sort-Object CreationTime -Descending | Select-Object -Skip 10
                foreach ($oldBackup in $oldBackups) {
                    Remove-Item -LiteralPath $oldBackup.FullName -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
    } finally {
        # 即使中途失敗，也立即寫回已完成部署項目的雜湊，避免下次重跑被誤判為使用者改動而卡死。
        if (-not $CheckOnly -and ($manifestDirty -or -not (Test-Path -LiteralPath $manifestPath))) {
            $result = [ordered]@{
                schemaVersion = 1
                source = $homeRepo
                generatedAt = (Get-Date).ToString('o')
                excluded = @{
                    codexStandaloneSkills = '.codex\skills is preserved for individual local Skills and is not overwritten by this shared deployment.'
                    codexSystemSkills = '.codex\skills\.system is managed by Codex and is never overwritten.'
                    routing = 'configs\skills-manifest.json controls shared, Codex-only, and Antigravity-only Skill deployment.'
                }
                items = @($new.Keys | Sort-Object | ForEach-Object { [ordered]@{ target = $_; hash = $new[$_] } })
            }
            $json = $result | ConvertTo-Json -Depth 5
            New-Item -ItemType Directory -Path (Split-Path -Parent $manifestPath) -Force | Out-Null
            [System.IO.File]::WriteAllText($manifestPath, $json, [System.Text.UTF8Encoding]::new($false))
            Write-Output "Manifest: $manifestPath"
        }
    }
} finally {
    if ($hasMutex -and $null -ne $syncMutex) {
        try { $syncMutex.ReleaseMutex() } catch {}
    }
    if ($null -ne $syncMutex) {
        $syncMutex.Dispose()
    }
}
