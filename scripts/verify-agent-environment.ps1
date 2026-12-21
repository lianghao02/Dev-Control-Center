# UTF-8 Compatibility
[CmdletBinding()]
param(
    [switch]$Detailed,
    [switch]$SkipMcpConfig,
    [switch]$SkipHooksConfig
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

try {
    [Console]::InputEncoding = [System.Text.Encoding]::UTF8
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $global:OutputEncoding = [System.Text.Encoding]::UTF8
} catch {}

. (Join-Path $PSScriptRoot 'lib\skill-deployment.ps1')

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "  LiangHao Agent 環境驗證 (verify-agent-environment)" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan

$resolverScript = Join-Path $PSScriptRoot 'skill-resolver.ps1'
if (-not (Test-Path -LiteralPath $resolverScript -PathType Leaf)) {
    throw "找不到 Skill 解析器：$resolverScript"
}

$report = [ordered]@{
    SkillHome = $null
    Version = $null
    ResolutionSource = $null
    ResolverPass = $false
    CanonicalFilesPass = $false
    AntigravityReferencePass = $false
    CodexReferencePass = $false
    NodePass = $false
    AutomaticSkillDeployment = 'NOT VERIFIED'
    DeploymentTargetsChecked = 0
    CheckDetails = @()
}

# 1. 驗證 Resolver
try {
    $res = & $resolverScript -Detailed
    if ($res.Status -eq 'FOUND' -and (Test-Path -LiteralPath $res.SkillHome)) {
        $report.SkillHome = $res.SkillHome
        $report.Version = $res.Version
        $report.ResolutionSource = $res.Source
        $report.ResolverPass = $true
        $report.CheckDetails += "[PASS] Resolver 成功解析 Skill: $($res.SkillHome) (來源: $($res.Source), 版本: $($res.Version))"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Green
    } else {
        $report.CheckDetails += "[FAIL] Resolver 無法找到 Skill"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    }
} catch {
    $report.CheckDetails += "[FAIL] Resolver 執行異常: $($_.Exception.Message)"
    Write-Host $report.CheckDetails[-1] -ForegroundColor Red
}

# 2. 驗證 Canonical Skill 核心結構
if ($report.ResolverPass) {
    $requiredFiles = @(
        'VERSION',
        'SKILL.md',
        'references\task-workflows.md',
        'references\product-discovery-and-planning.md',
        'references\release-and-changelog.md',
        'references\env-and-safety.md',
        'templates\handoff.md',
        'examples\sample-handoff.md'
    )

    $missing = @()
    foreach ($rf in $requiredFiles) {
        $p = Join-Path $report.SkillHome $rf
        if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
            $missing += $rf
        }
    }

    if ($missing.Count -eq 0) {
        $report.CanonicalFilesPass = $true
        $report.CheckDetails += "[PASS] Canonical 結構檢驗完整 (共 $($requiredFiles.Count) 項標準檔案/目錄就緒)"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Green
    } else {
        $report.CheckDetails += "[FAIL] Canonical 結構缺少檔案: $($missing -join ', ')"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    }
}

# 3. 驗證 Antigravity 與 Codex 核心全域設定（AGENTS.md 與 hooks.json）已同步至中央來源
$homeRepoRoot = if ($report.ResolverPass -and $res.PSObject.Properties['ControlCenterPath'] -and -not [string]::IsNullOrWhiteSpace([string]$res.ControlCenterPath)) {
    [string]$res.ControlCenterPath
} else {
    Split-Path -Parent $PSScriptRoot
}
$normalizedHomeRepo = [IO.Path]::GetFullPath($homeRepoRoot).TrimEnd('\', '/')
if ($normalizedHomeRepo -match '^[a-z]:') {
    $normalizedHomeRepo = $normalizedHomeRepo.Substring(0, 1).ToUpperInvariant() + $normalizedHomeRepo.Substring(1)
}
$canonicalAgents = Join-Path $homeRepoRoot 'configs\AGENTS.md'
$canonicalAgentsHash = if (Test-Path -LiteralPath $canonicalAgents -PathType Leaf) { Get-TreeHash $canonicalAgents } else { $null }

if ($report.ResolverPass) {
    $agyAgents = Join-Path $env:USERPROFILE '.gemini\config\AGENTS.md'
    $agyMcp = Join-Path $env:USERPROFILE '.gemini\config\mcp_config.json'
    $canonicalMcp = Join-Path $homeRepoRoot 'configs\mcp_config.json'
    $agyHooks = Join-Path $env:USERPROFILE '.gemini\config\hooks.json'
    $canonicalHooks = Join-Path $homeRepoRoot 'configs\hooks.json'
    $agyIssues = @()

    if (-not $canonicalAgentsHash) {
        $agyIssues += "中央來源缺少 configs\AGENTS.md"
    } elseif (-not (Test-Path -LiteralPath $agyAgents -PathType Leaf)) {
        $agyIssues += "缺少部署檔：$agyAgents"
    } elseif ((Get-TreeHash $agyAgents) -ne $canonicalAgentsHash) {
        $agyIssues += "內容與中央來源不一致：$agyAgents"
    }

    if (-not $SkipMcpConfig) {
        if (-not (Test-Path -LiteralPath $canonicalMcp -PathType Leaf)) {
            $agyIssues += "中央來源缺少 configs\mcp_config.json"
        } else {
            $resolvedHomeRepo = $normalizedHomeRepo.Replace('\', '/')
            $expectedMcpText = (Get-Content -LiteralPath $canonicalMcp -Raw -Encoding UTF8).Replace('__HOME_REPO__', $resolvedHomeRepo)
            $expectedMcpStream = [IO.MemoryStream]::new([Text.Encoding]::UTF8.GetBytes($expectedMcpText))
            try { $expectedMcpHash = (Get-FileHash -InputStream $expectedMcpStream -Algorithm SHA256).Hash }
            finally { $expectedMcpStream.Dispose() }
            if (-not (Test-Path -LiteralPath $agyMcp -PathType Leaf)) {
                $agyIssues += "缺少部署檔：$agyMcp"
            } elseif ((Get-FileHash -LiteralPath $agyMcp -Algorithm SHA256).Hash -ne $expectedMcpHash) {
                $agyIssues += "內容與中央來源不一致：$agyMcp"
            }
        }
    }

    if (-not $SkipHooksConfig) {
        if (-not (Test-Path -LiteralPath $canonicalHooks -PathType Leaf)) {
            $agyIssues += "中央來源缺少 configs\hooks.json"
        } else {
            $resolvedHomeRepo = $normalizedHomeRepo.Replace('\', '/')
            $expectedHooksText = (Get-Content -LiteralPath $canonicalHooks -Raw -Encoding UTF8).Replace('__HOME_REPO__', $resolvedHomeRepo)
            $expectedHooksStream = [IO.MemoryStream]::new([Text.Encoding]::UTF8.GetBytes($expectedHooksText))
            try { $expectedHooksHash = (Get-FileHash -InputStream $expectedHooksStream -Algorithm SHA256).Hash }
            finally { $expectedHooksStream.Dispose() }
            if (-not (Test-Path -LiteralPath $agyHooks -PathType Leaf)) {
                $agyIssues += "缺少部署檔：$agyHooks"
            } elseif ((Get-FileHash -LiteralPath $agyHooks -Algorithm SHA256).Hash -ne $expectedHooksHash) {
                $agyIssues += "內容與中央來源不一致：$agyHooks"
            }
        }
    }

    if ($agyIssues.Count -eq 0) {
        $report.AntigravityReferencePass = $true
        $checkedItems = @('全域憲法')
        if (-not $SkipMcpConfig) { $checkedItems += 'mcp_config.json' }
        if (-not $SkipHooksConfig) { $checkedItems += 'hooks.json' }
        $report.CheckDetails += "[PASS] Antigravity $($checkedItems -join '、') 已與中央來源一致"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Green
    } else {
        $report.CheckDetails += "[FAIL] Antigravity 全域設定檢核未通過：$($agyIssues -join '；')"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    }
}

if ($report.ResolverPass) {
    $codexAgents = Join-Path $env:USERPROFILE '.codex\AGENTS.md'
    $codexIssues = @()

    if (-not $canonicalAgentsHash) {
        $codexIssues += "中央來源缺少 configs\AGENTS.md"
    } elseif (-not (Test-Path -LiteralPath $codexAgents -PathType Leaf)) {
        $codexIssues += "缺少部署檔：$codexAgents"
    } elseif ((Get-TreeHash $codexAgents) -ne $canonicalAgentsHash) {
        $codexIssues += "內容與中央來源不一致：$codexAgents"
    }

    if ($codexIssues.Count -eq 0) {
        $report.CodexReferencePass = $true
        $report.CheckDetails += "[PASS] Codex 全域憲法已與中央來源一致"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Green
    } else {
        $report.CheckDetails += "[FAIL] Codex 全域設定檢核未通過：$($codexIssues -join '；')"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    }
}

# 3b. 驗證 Node.js 執行環境（session-health-guard Hook 相依）
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue | Select-Object -First 1
if ($nodeCmd) {
    try {
        $nodeOut = @(& $nodeCmd.Source --version 2>$null)
        $nodeExit = $LASTEXITCODE
        $nodeVer = if ($nodeOut.Count -gt 0) { [string]$nodeOut[0] } else { '' }
        if ($nodeExit -eq 0 -and -not [string]::IsNullOrWhiteSpace($nodeVer)) {
            $report.NodePass = $true
            $report.CheckDetails += "[PASS] Node.js 可用 ($($nodeVer.Trim()))"
            Write-Host $report.CheckDetails[-1] -ForegroundColor Green
        } else {
            $report.CheckDetails += "[FAIL] node --version 執行失敗（結束碼：$nodeExit）"
            Write-Host $report.CheckDetails[-1] -ForegroundColor Red
        }
    } catch {
        $report.CheckDetails += "[FAIL] Node.js 執行異常：$($_.Exception.Message)"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    }
} else {
    $report.CheckDetails += "[FAIL] 找不到 node 執行檔（session-health-guard Hook 無法執行）"
    Write-Host $report.CheckDetails[-1] -ForegroundColor Red
}

# 4. 依部署分流清單逐一比對受管 Skill 的整個目錄。
try {
    $plan = Get-SkillDeploymentPlan (Split-Path -Parent $PSScriptRoot) $env:USERPROFILE
    if ($plan.Items.Count -eq 0) { throw 'Skill 分流清單沒有任何部署目標。' }
    $sourceHashes = @{}
    $report.AutomaticSkillDeployment = 'PASS'
    foreach ($item in $plan.Items) {
        $label = "$($item.Platform) / $($item.Name)"
        $sourceFile = Join-Path $item.Source 'SKILL.md'
        $targetFile = Join-Path $item.Target 'SKILL.md'
        $report.DeploymentTargetsChecked++
        $problem = if (-not (Test-Path -LiteralPath $sourceFile -PathType Leaf)) {
            "中央來源缺少 SKILL.md：$sourceFile"
        } elseif (-not (Test-Path -LiteralPath $targetFile -PathType Leaf)) {
            "部署目標缺少 SKILL.md：$targetFile"
        } else {
            if (-not $sourceHashes.ContainsKey($item.Source)) {
                $sourceHashes[$item.Source] = Get-TreeHash $item.Source
            }
            if ($sourceHashes[$item.Source] -ne (Get-TreeHash $item.Target)) {
                "部署目錄內容與中央來源不同：$($item.Target)"
            }
        }
        if ($problem) {
            $report.AutomaticSkillDeployment = 'FAIL'
            $report.CheckDetails += "[FAIL] ${label}：$problem"
            Write-Host $report.CheckDetails[-1] -ForegroundColor Red
        }
    }

    # 解析器可能指向另一份工作區，需核對其核心 Skill 與部署來源一致。
    $canonical = Join-Path (Split-Path -Parent $PSScriptRoot) 'configs\skills\lianghao-development'
    if (-not $sourceHashes.ContainsKey($canonical)) {
        $report.AutomaticSkillDeployment = 'FAIL'
        $report.CheckDetails += "[FAIL] 部署清單未涵蓋核心 Skill：$canonical"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    } elseif ($report.ResolverPass -and $report.SkillHome -ne $canonical -and
              (Get-TreeHash $report.SkillHome) -ne $sourceHashes[$canonical]) {
        $report.AutomaticSkillDeployment = 'FAIL'
        $report.CheckDetails += "[FAIL] Resolver 選取的 lianghao-development 與中央部署來源內容不同：$($report.SkillHome)"
        Write-Host $report.CheckDetails[-1] -ForegroundColor Red
    }

    # 重新確認檢查期間中央來源未被並發修改
    foreach ($srcPath in @($sourceHashes.Keys)) {
        if ((Get-TreeHash $srcPath) -ne $sourceHashes[$srcPath]) {
            $report.AutomaticSkillDeployment = 'FAIL'
            $report.CheckDetails += "[FAIL] 驗證期間中央來源發生異動：$srcPath"
            Write-Host $report.CheckDetails[-1] -ForegroundColor Red
        }
    }
} catch {
    $report.AutomaticSkillDeployment = 'FAIL'
    $report.CheckDetails += "[FAIL] Skill 部署檢查無法完成：$($_.Exception.Message)"
    Write-Host $report.CheckDetails[-1] -ForegroundColor Red
}
if ($report.AutomaticSkillDeployment -eq 'PASS') {
    $report.CheckDetails += "[PASS] $($report.DeploymentTargetsChecked) 個 Skill 部署目標與中央來源一致"
    Write-Host $report.CheckDetails[-1] -ForegroundColor Green
}

$allPass = $report.ResolverPass -and $report.CanonicalFilesPass -and $report.AntigravityReferencePass -and $report.CodexReferencePass -and $report.NodePass -and ($report.AutomaticSkillDeployment -eq 'PASS')

Write-Host "-----------------------------------------------------------------" -ForegroundColor Cyan
Write-Host "驗證總結：$(if ($allPass) { '全數通過 (ALL PASS)' } else { '未完全通過' })" -ForegroundColor $(if ($allPass) { 'Green' } else { 'Red' })
Write-Host "=================================================================" -ForegroundColor Cyan

if ($Detailed) {
    return [PSCustomObject]$report
}

if (-not $allPass) {
    exit 1
}
