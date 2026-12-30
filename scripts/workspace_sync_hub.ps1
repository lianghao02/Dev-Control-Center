[CmdletBinding()]
param(
    [string]$DevelopmentRoot = '',
    [ValidateSet('Menu', 'Auto', 'Pull', 'Push', 'SyncAI', 'Scan', 'QuickScan')]
    [string]$Action = 'Menu'
)

$ErrorActionPreference = 'Continue'
Set-StrictMode -Off
. (Join-Path $PSScriptRoot 'lib\bootstrap.ps1')
. (Join-Path $PSScriptRoot 'lib\git-status.ps1')

$homeRepo = Split-Path -Parent $PSScriptRoot
$projectPowerShell = Get-HomePowerShell
if ([string]::IsNullOrWhiteSpace($DevelopmentRoot)) { $DevelopmentRoot = Get-HomeDevelopmentRoot $homeRepo }
$devRoot = [IO.Path]::GetFullPath($DevelopmentRoot)
$manifestPath = Join-Path $homeRepo 'development-repositories.json'
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "找不到專案清冊：$manifestPath" }
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$githubOwner = [string]$manifest.githubOwner
if ([string]::IsNullOrWhiteSpace($githubOwner)) { throw "專案清冊缺少 GitHub owner：$manifestPath" }
$repositories = @($manifest.repositories)

function Get-StateColor([string]$State) {
    switch ($State) {
        'Clean' { 'Green' }; 'Synced' { 'Green' }; 'Ahead' { 'Magenta' }; 'Behind' { 'Cyan' }
        'Modified' { 'Yellow' }; 'Diverged' { 'Red' }; 'Conflict' { 'Red' }; 'Missing' { 'DarkYellow' }
        'Unknown' { 'DarkGray' }
        default { 'Red' }
    }
}

function Pad-ColText([string]$Text, [int]$TargetWidth) {
    $w = 0
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $c = [int][char]$Text[$i]
        if (
            ($c -ge 0x1100 -and $c -le 0x115F) -or
            ($c -ge 0x2E80 -and $c -le 0x303E) -or
            ($c -ge 0x3040 -and $c -le 0xA4CF) -or
            ($c -ge 0xAC00 -and $c -le 0xD7A3) -or
            ($c -ge 0xF900 -and $c -le 0xFAFF) -or
            ($c -ge 0xFE10 -and $c -le 0xFE6F) -or
            ($c -ge 0xFF00 -and $c -le 0xFF60) -or
            ($c -ge 0xFFE0 -and $c -le 0xFFE6)
        ) { $w += 2 } else { $w += 1 }
    }
    if ($w -ge $TargetWidth) { return $Text }
    return $Text + (' ' * ($TargetWidth - $w))
}

function Get-StateLabel([string]$State) {
    switch ($State) {
        'Clean' { '已同步' }
        'Synced' { '已同步' }
        'Modified' { '有未存檔修改' }
        'Ahead' { '待上傳' }
        'Behind' { '待拉取新版' }
        'Diverged' { '版本分歧' }
        'Conflict' { '合併衝突' }
        'Missing' { '尚未下載' }
        'Unknown' { '無法確認' }
        default { '異常' }
    }
}

function Write-ProjectState([object]$Status) {
    $symbol = switch ($Status.State) {
        'Clean' { '✓' }; 'Synced' { '✓' }; 'Ahead' { '↑' }; 'Behind' { '↓' }; 'Modified' { '!' }
        'Diverged' { '↕' }; 'Conflict' { '✕' }; 'Missing' { '?' }; 'Unknown' { '○' }; default { '✕' }
    }
    $ver = if ($Status.Version) { "[{0}]" -f $Status.Version } else { '' }
    $nameCol = Pad-ColText $Status.Name 38
    $verCol = Pad-ColText $ver 11
    Write-Host ("  {0}  {1}  {2} {3}" -f $nameCol, $verCol, $symbol, $Status.Detail) -ForegroundColor (Get-StateColor $Status.State)
}

function Write-UnmanagedRepositoriesHint {
    $managedFolders = @($repositories | ForEach-Object { [string]$_.folder })
    $unmanaged = @(Get-UnmanagedGitRepositories -DevelopmentRoot $devRoot -ManagedFolders $managedFolders)
    if ($unmanaged.Count -eq 0) { return }
    Write-Host ''
    Write-Host ("⚠️  偵測到 {0} 個未列入 development-repositories.json 的 Git 資料夾（本次未同步）：" -f $unmanaged.Count) -ForegroundColor Yellow
    foreach ($folderName in $unmanaged) {
        Write-Host "    - $folderName" -ForegroundColor Yellow
    }
    Write-Host '   若需納入一鍵同步，請將該專案加入 00_Dev-Control-Center\development-repositories.json。' -ForegroundColor DarkYellow
}

function Get-WorkspaceStatus([switch]$QuickScan, [switch]$HideUnmanagedHint) {
    $scanDesc = if ($QuickScan) { '快速本機掃描（只看不連線）' } else { '完整遠端對齊掃描（含抓取最新進度）' }
    Write-Host '────────────────────────────────────────────────────────────────────────' -ForegroundColor DarkCyan
    Write-Host "  專案狀態掃描 · $scanDesc" -ForegroundColor Cyan
    Write-Host "  工作目錄：$devRoot" -ForegroundColor DarkGray
    Write-Host '────────────────────────────────────────────────────────────────────────' -ForegroundColor DarkCyan
    $results = New-Object 'System.Collections.Generic.List[object]'
    # 快速掃描只讀取各 Repository 的本機狀態；在 PowerShell 7 可安全限制為 4 條平行工作，
    # Windows PowerShell 5.1 則維持序列流程，確保全新 Windows 電腦可直接使用。
    $canUseParallelQuickScan = $QuickScan -and $PSVersionTable.PSVersion.Major -ge 7
    if ($canUseParallelQuickScan) {
        $bootstrapPath = Join-Path $PSScriptRoot 'lib\bootstrap.ps1'
        $gitStatusPath = Join-Path $PSScriptRoot 'lib\git-status.ps1'
        $parallelInput = for ($i = 0; $i -lt $repositories.Count; $i++) {
            [PSCustomObject]@{ Index = $i + 1; Repository = $repositories[$i] }
        }
        $parallelResults = @($parallelInput | ForEach-Object -Parallel {
                . $using:bootstrapPath
                . $using:gitStatusPath
                $entry = $_
                $repository = $entry.Repository
                $index = $entry.Index
                $name = [string]$repository.folder
                $path = Join-Path $using:devRoot $name
                $status = Get-ManagedRepositoryStatus -RepositoryPath $path
                [PSCustomObject]@{
                    Index = $index
                    Name = $name
                    Version = Get-RepositoryVersion -RepoPath $path
                    Status = $status
                }
            } -ThrottleLimit 4)

        foreach ($entry in ($parallelResults | Sort-Object Index)) {
            $status = $entry.Status
            $status | Add-Member -NotePropertyName Index -NotePropertyValue $entry.Index -Force
            $status | Add-Member -NotePropertyName Name -NotePropertyValue $entry.Name -Force
            $status | Add-Member -NotePropertyName Version -NotePropertyValue $entry.Version -Force
            $results.Add($status)
            Write-ProjectState $status
        }
    } else {
        $index = 0
        foreach ($repository in $repositories) {
            $index++
            $name = [string]$repository.folder
            $path = Join-Path $devRoot $name
            $status = Get-ManagedRepositoryStatus -RepositoryPath $path
            if (-not $QuickScan -and $status.State -notin @('Missing', 'Error', 'Unknown', 'Conflict')) {
                $safePath = $path.Replace('\', '/')
                $null = @(git -c "safe.directory=$safePath" -C $path fetch origin --prune --quiet 2>$null)
                if ($LASTEXITCODE -ne 0) {
                    $status.State = 'Unknown'; $status.Detail = '無法連線遠端或查詢失敗 (無法確認)'
                } else {
                    $status = Get-ManagedRepositoryStatus -RepositoryPath $path
                }
            }
            $repoVer = Get-RepositoryVersion -RepoPath $path
            $status | Add-Member -NotePropertyName Index -NotePropertyValue $index -Force
            $status | Add-Member -NotePropertyName Name -NotePropertyValue $name -Force
            $status | Add-Member -NotePropertyName Version -NotePropertyValue $repoVer -Force
            $results.Add($status)
            Write-ProjectState $status
        }
    }
    Write-Host '────────────────────────────────────────────────────────────────────────' -ForegroundColor DarkCyan
    $summary = $results | Group-Object State | ForEach-Object { "{0}：{1}" -f (Get-StateLabel $_.Name), $_.Count }
    Write-Host ("  狀態摘要 · {0}" -f ($summary -join '  ｜  ')) -ForegroundColor White
    Write-Host '────────────────────────────────────────────────────────────────────────' -ForegroundColor DarkCyan
    if (-not $HideUnmanagedHint) {
        Write-UnmanagedRepositoriesHint
    }
    return $results.ToArray()
}

function Invoke-PullAll([object[]]$ScanList) {
    $updatedCount = 0
    foreach ($item in $ScanList) {
        if ($item.State -eq 'Unknown') {
            Write-Host "🛡️  $($item.Name)：$($item.Detail)；已略過安全快轉。" -ForegroundColor Yellow
            continue
        }
        # 真正操作前重新檢查 Git 狀態 (安全規則 3)
        $fresh = Get-ManagedRepositoryStatus -RepositoryPath $item.Path
        if ($fresh.State -ne 'Behind') {
            if ($fresh.State -in @('Modified', 'Diverged', 'Conflict', 'Unknown', 'Error')) {
                Write-Host "🛡️  $($item.Name)：$($fresh.Detail)；已略過安全快轉。" -ForegroundColor Yellow
            }
            continue
        }
        Write-Host "⏳ 正在安全快轉：$($item.Name) ($($fresh.Detail))" -ForegroundColor Yellow
        $safePath = $item.Path.Replace('\', '/')
        $null = @(git -c "safe.directory=$safePath" -C $item.Path merge --ff-only '@{upstream}' 2>$null)
        if ($LASTEXITCODE -eq 0) {
            $updatedCount++
            Write-Host "✅ $($item.Name)：已完成安全快轉" -ForegroundColor Green
        }
        else { Write-Host "❌ $($item.Name)：安全快轉失敗，未自動合併。請先檢查 git status。" -ForegroundColor Red }
    }
    return $updatedCount
}

function Invoke-PushExistingCommits([object[]]$ScanList) {
    $pushedCount = 0
    foreach ($item in $ScanList) {
        if ($item.State -eq 'Unknown') {
            Write-Host "🛡️  $($item.Name)：$($item.Detail)；僅 Push 模式未進行任何提交或修改。" -ForegroundColor Yellow
            continue
        }
        # 真正操作前重新檢查 Git 狀態 (安全規則 3)
        $fresh = Get-ManagedRepositoryStatus -RepositoryPath $item.Path
        if ($fresh.State -ne 'Ahead') {
            if ($fresh.State -in @('Modified', 'Behind', 'Diverged', 'Conflict', 'Unknown', 'Error')) {
                Write-Host "🛡️  $($item.Name)：$($fresh.Detail)；僅 Push 模式未進行任何提交或修改。" -ForegroundColor Yellow
            }
            continue
        }
        Write-Host "⏳ 正在推送既有提交：$($item.Name) ($($fresh.Detail))" -ForegroundColor Yellow
        $safePath = $item.Path.Replace('\', '/')
        $null = @(git -c "safe.directory=$safePath" -C $item.Path push 2>$null)
        if ($LASTEXITCODE -eq 0) {
            $pushedCount++
            Write-Host "✅ $($item.Name)：既有提交已推送" -ForegroundColor Green
        }
        else { Write-Host "❌ $($item.Name)：推送失敗；未建立新提交。" -ForegroundColor Red }
    }
    return $pushedCount
}

function Invoke-CloneMissingRepositories {
    foreach ($repository in $repositories) {
        $folder = [string]$repository.folder
        $repositoryName = [string]$repository.repository
        $path = Join-Path $devRoot $folder

        # 只有目錄確實不存在時才可 Clone；既有目錄一律不覆寫。
        if (Test-Path -LiteralPath $path) {
            $existing = Get-ManagedRepositoryStatus -RepositoryPath $path
            if ($existing.State -eq 'Error') {
                Write-Host "🛡️  $folder：$($existing.Detail)；既有目錄受保護，未覆寫或 Clone。" -ForegroundColor Yellow
            }
            continue
        }

        if ([string]::IsNullOrWhiteSpace($repositoryName)) {
            Write-Host "❌ $folder：專案清冊缺少 GitHub Repository 名稱，未 Clone。" -ForegroundColor Red
            continue
        }

        $remoteUrl = "https://github.com/$githubOwner/$repositoryName.git"
        Write-Host "⏳ 正在 Clone：$folder" -ForegroundColor Yellow
        & git clone --origin origin $remoteUrl $path
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ $folder：Clone 完成" -ForegroundColor Green
        } else {
            Write-Host "❌ $folder：Clone 失敗；保留現有檔案供人工檢查，未自動刪除。" -ForegroundColor Red
        }
    }
}

function Invoke-DeployAgentConfiguration {
    $syncScript = Join-Path $homeRepo 'scripts\sync_codex.ps1'
    if (-not (Test-Path -LiteralPath $syncScript -PathType Leaf)) { Write-Host '❌ 找不到 Agent 設定部署腳本。' -ForegroundColor Red; return }
    Write-Host '🔀 正在部署受管 Agent 設定與 Skills（不覆寫未受管或已修改目標）...' -ForegroundColor Yellow
    & $projectPowerShell -NoProfile -ExecutionPolicy Bypass -File $syncScript -Execute
    if ($LASTEXITCODE -ne 0) { Write-Host '❌ Agent 設定未完成部署；請依上方訊息處理受保護目標。' -ForegroundColor Red }
}

switch ($Action) {
    'Auto' {
        # 先補齊缺少的 Repository，再執行單次完整遠端掃描（避免重複三輪 git fetch）
        Invoke-CloneMissingRepositories
        $current = Get-WorkspaceStatus
        $pulled = Invoke-PullAll $current
        $pushed = Invoke-PushExistingCommits $current
        if (($pulled + $pushed) -gt 0) {
            $null = Get-WorkspaceStatus -QuickScan -HideUnmanagedHint
        }
        break
    }
    'Pull' {
        $current = Get-WorkspaceStatus
        [void](Invoke-PullAll $current)
        break
    }
    'Push' {
        $current = Get-WorkspaceStatus
        [void](Invoke-PushExistingCommits $current)
        break
    }
    'SyncAI' {
        Invoke-DeployAgentConfiguration
        break
    }
    'Scan' {
        $null = Get-WorkspaceStatus
        break
    }
    'QuickScan' {
        $null = Get-WorkspaceStatus -QuickScan
        break
    }
    default {
        $current = Get-WorkspaceStatus
        Write-Host ''
        Write-Host '  [1] ⚡ 智慧同步：安全 Pull → 部署受管 Agent 設定 → 僅 Push 既有提交' -ForegroundColor Yellow
        Write-Host '  [2] ⬇️  僅安全 Pull（只處理 Behind 且工作目錄乾淨的專案）'
        Write-Host '  [3] ⬆️  僅 Push 既有提交（不執行 git add 或 git commit）'
        Write-Host '  [4] 🔀 部署受管 AI 憲法與 Skills（保護個人修改）'
        Write-Host '  [0] 離開'
        $choice = (Read-Host '請輸入選項 (0-4)').Trim()
        switch ($choice) {
            '1' {
                $pulled = Invoke-PullAll $current
                Invoke-DeployAgentConfiguration
                $pushed = Invoke-PushExistingCommits $current
                if (($pulled + $pushed) -gt 0) {
                    $null = Get-WorkspaceStatus -QuickScan -HideUnmanagedHint
                }
            }
            '2' { [void](Invoke-PullAll $current) }
            '3' { [void](Invoke-PushExistingCommits $current) }
            '4' { Invoke-DeployAgentConfiguration }
            default { Write-Host '已離開，未執行任何寫入操作。' -ForegroundColor Gray }
        }
    }
}
