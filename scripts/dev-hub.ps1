# UTF-8 with BOM (PowerShell 5.1 & 7 Compatible)
[CmdletBinding()]
param(
    [ValidateSet('Menu', 'QuickScan', 'SafeSync', 'AgentCheck', 'AgentSync', 'AgentVerify', 'AgyCheck', 'AgySync', 'AgyExport', 'Environment')]
    [string]$Action = 'Menu',
    [switch]$PreviewOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

. (Join-Path $PSScriptRoot 'lib\bootstrap.ps1')
. (Join-Path $PSScriptRoot 'lib\git-status.ps1')

$script:HomeRepo = Split-Path -Parent $PSScriptRoot
$script:DevRoot = Get-HomeDevelopmentRoot $script:HomeRepo
$script:PowerShellHost = Get-HomePowerShell
$script:ESC = [char]27
$script:AnsiEnabled = $false

function Enable-VirtualTerminal {
    try {
        if ($PSVersionTable.PSVersion.Major -ge 7) {
            return (-not [Console]::IsOutputRedirected) -or ($env:WT_SESSION -or $env:TERM_PROGRAM)
        }
        if ([Console]::IsOutputRedirected) { return $false }
        if (-not ('LiangHao.DevHubConsole' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace LiangHao {
    public static class DevHubConsole {
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern IntPtr GetStdHandle(int nStdHandle);
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool GetConsoleMode(IntPtr hConsoleHandle, out uint lpMode);
        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern bool SetConsoleMode(IntPtr hConsoleHandle, uint dwMode);
        public static bool EnableVT() {
            IntPtr h = GetStdHandle(-11);
            uint mode;
            if (!GetConsoleMode(h, out mode)) return false;
            return SetConsoleMode(h, mode | 0x0004);
        }
    }
}
'@ -ErrorAction Stop
        }
        return [LiangHao.DevHubConsole]::EnableVT()
    } catch {
        return $false
    }
}

$script:AnsiEnabled = Enable-VirtualTerminal

# 24-bit 柔配色（日系鋼筆藍墨 × 暖米白 × 翡翠綠／琥珀黃／磚紅）
function Format-Fg([int]$R, [int]$G, [int]$B, [string]$Text) {
    if (-not $script:AnsiEnabled) { return $Text }
    return "$($script:ESC)[38;2;$R;$G;${B}m$Text$($script:ESC)[0m"
}

function Format-FgBg([int]$FR, [int]$FG, [int]$FB, [int]$BR, [int]$BG, [int]$BB, [string]$Text, [switch]$Bold) {
    if (-not $script:AnsiEnabled) { return $Text }
    $b = if ($Bold) { '1;' } else { '' }
    return "$($script:ESC)[${b}38;2;$FR;$FG;${FB};48;2;$BR;$BG;${BB}m$Text$($script:ESC)[0m"
}

function Format-BoldFg([int]$R, [int]$G, [int]$B, [string]$Text) {
    if (-not $script:AnsiEnabled) { return $Text }
    return "$($script:ESC)[1;38;2;$R;$G;${B}m$Text$($script:ESC)[0m"
}

function Strip-Ansi([string]$Text) {
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    return [regex]::Replace($Text, "$([char]27)\[[0-9;]*[A-Za-z]", '')
}

function Get-CharDisplayWidth([int]$Code) {
    if ($Code -lt 0x20) { return 0 }
    if (
        ($Code -ge 0x1100 -and $Code -le 0x115F) -or
        ($Code -ge 0x2E80 -and $Code -le 0x303E) -or
        ($Code -ge 0x3040 -and $Code -le 0xA4CF) -or
        ($Code -ge 0xAC00 -and $Code -le 0xD7A3) -or
        ($Code -ge 0xF900 -and $Code -le 0xFAFF) -or
        ($Code -ge 0xFE10 -and $Code -le 0xFE6F) -or
        ($Code -ge 0xFF00 -and $Code -le 0xFF60) -or
        ($Code -ge 0xFFE0 -and $Code -le 0xFFE6)
    ) {
        return 2
    }
    return 1
}

function Get-DisplayWidth([string]$Text) {
    $plain = Strip-Ansi $Text
    $width = 0
    for ($i = 0; $i -lt $plain.Length; $i++) {
        $width += Get-CharDisplayWidth ([int][char]$plain[$i])
    }
    return $width
}

function Clip-DisplayText([string]$Text, [int]$MaxWidth) {
    if ($MaxWidth -le 0) { return '' }
    if ((Get-DisplayWidth $Text) -le $MaxWidth) { return $Text }
    $sb = New-Object System.Text.StringBuilder
    $w = 0
    $limit = [Math]::Max(1, $MaxWidth - 1)
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $ch = $Text[$i]
        $cw = Get-CharDisplayWidth ([int][char]$ch)
        if ($w + $cw -gt $limit) { break }
        [void]$sb.Append($ch)
        $w += $cw
    }
    if ($MaxWidth -ge 2) { [void]$sb.Append('…') }
    return $sb.ToString()
}

function Pad-DisplayRight([string]$Text, [int]$TargetWidth) {
    $w = Get-DisplayWidth $Text
    if ($w -ge $TargetWidth) { return $Text }
    return $Text + (' ' * ($TargetWidth - $w))
}

function Wrap-DisplayText([string]$Text, [int]$MaxWidth) {
    if ([string]::IsNullOrEmpty($Text)) { return @('') }
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $sb = New-Object System.Text.StringBuilder
    $w = 0
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $ch = $Text[$i]
        if ($ch -eq "`n") {
            $lines.Add($sb.ToString())
            $sb.Clear() | Out-Null
            $w = 0
            continue
        }
        $cw = Get-CharDisplayWidth ([int][char]$ch)
        if ($w + $cw -gt $MaxWidth -and $w -gt 0) {
            $lines.Add($sb.ToString())
            $sb.Clear() | Out-Null
            $w = 0
        }
        [void]$sb.Append($ch)
        $w += $cw
    }
    $lines.Add($sb.ToString())
    return @($lines)
}

function Get-ConsoleWidthSafe {
    try {
        if (-not [Console]::IsOutputRedirected -and [Console]::WindowWidth -ge 50) {
            return [Math]::Min(104, [Console]::WindowWidth - 2)
        }
    } catch {}
    return 86
}

function Get-QuickDashboardSnapshot([switch]$ShowProgress) {
    $snap = [ordered]@{
        Total = 0
        Clean = 0
        Modified = 0
        Ahead = 0
        Behind = 0
        Attention = 0
        Missing = 0
        Highlights = New-Object 'System.Collections.Generic.List[string]'
        AiAligned = $true
        AiSummary = 'AI 規則：已對齊'
        ScannedAt = (Get-Date).ToString('HH:mm:ss')
    }

    $manifestPath = Join-Path $script:HomeRepo 'development-repositories.json'
    if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
        try {
            $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $repos = @($manifest.repositories)
            $snap.Total = $repos.Count
            $gitStatusLib = Join-Path $PSScriptRoot 'lib\git-status.ps1'
            $renderBar = $ShowProgress -and (-not [Console]::IsOutputRedirected)

            if ($renderBar) {
                Write-SectionBanner -Title 'LiangHao 開發中樞' -Subtitle "正在平行檢查 $($snap.Total) 個專案與 AI 環境狀態..."
            }

            $pool = [RunspaceFactory]::CreateRunspacePool(1, 8)
            $pool.Open()
            $jobs = New-Object 'System.Collections.Generic.List[object]'
            try {
                foreach ($r in $repos) {
                    $folder = [string]$r.folder
                    $repoPath = Join-Path $script:DevRoot $folder
                    $ps = [PowerShell]::Create()
                    $ps.RunspacePool = $pool
                    [void]$ps.AddScript({
                        param([string]$LibPath, [string]$FolderName, [string]$Path)
                        . $LibPath
                        $st = Get-ManagedRepositoryStatus -RepositoryPath $Path
                        return [PSCustomObject]@{ Folder = $FolderName; Status = $st }
                    }).AddArgument($gitStatusLib).AddArgument($folder).AddArgument($repoPath)
                    $jobs.Add([PSCustomObject]@{ PS = $ps; Handle = $ps.BeginInvoke() })
                }

                $doneCount = 0
                foreach ($job in $jobs) {
                    try {
                        $res = $job.PS.EndInvoke($job.Handle) | Select-Object -First 1
                        $doneCount++
                        if ($renderBar -and $snap.Total -gt 0) {
                            $barW = 28
                            $filled = [int][Math]::Round(($doneCount / $snap.Total) * $barW)
                            $bar = ('█' * $filled) + ('░' * ($barW - $filled))
                            $pct = [int][Math]::Round(($doneCount / $snap.Total) * 100)
                            [Console]::Write("`r  " + (Format-Fg 107 163 214 "[$bar]") + ' ' + (Format-Fg 220 227 236 "$doneCount/$($snap.Total) ($pct%)") + '   ')
                        }
                        if ($null -eq $res) { $snap.Attention++; continue }
                        $folder = $res.Folder
                        $st = $res.Status
                        switch ($st.State) {
                            'Clean' { $snap.Clean++ }
                            'Synced' { $snap.Clean++ }
                            'Modified' {
                                $snap.Modified++
                                if ($snap.Highlights.Count -lt 3) { $snap.Highlights.Add("$folder（未存 $($st.ModifiedFiles) 檔）") }
                            }
                            'Ahead' {
                                $snap.Ahead++
                                if ($snap.Highlights.Count -lt 3) { $snap.Highlights.Add("$folder（待上傳 $($st.Ahead) 筆）") }
                            }
                            'Behind' {
                                $snap.Behind++
                                if ($snap.Highlights.Count -lt 3) { $snap.Highlights.Add("$folder（有新版待拉取）") }
                            }
                            'Missing' {
                                $snap.Missing++
                                if ($snap.Highlights.Count -lt 3) { $snap.Highlights.Add("$folder（本機尚未下載）") }
                            }
                            default {
                                $snap.Attention++
                                if ($snap.Highlights.Count -lt 3) { $snap.Highlights.Add("$folder（需人工確認）") }
                            }
                        }
                    } catch {
                        $snap.Attention++
                    } finally {
                        $job.PS.Dispose()
                    }
                }
                if ($renderBar) { [Console]::WriteLine('') }
            } finally {
                $pool.Close()
                $pool.Dispose()
            }
        } catch {
            $snap.Attention++
        }
    }

    # 輕量核對中央憲法是否與本機 Codex／Antigravity 一致（< 10ms）
    try {
        $srcAgents = Join-Path $script:HomeRepo 'configs\AGENTS.md'
        if (Test-Path -LiteralPath $srcAgents -PathType Leaf) {
            $srcHash = (Get-FileHash -LiteralPath $srcAgents -Algorithm SHA256).Hash
            $targets = @(
                (Join-Path $env:USERPROFILE '.gemini\config\AGENTS.md'),
                (Join-Path $env:USERPROFILE '.codex\AGENTS.md')
            )
            foreach ($t in $targets) {
                if (-not (Test-Path -LiteralPath $t -PathType Leaf)) {
                    $snap.AiAligned = $false
                    $snap.AiSummary = 'AI 規則：尚未部署'
                    break
                }
                $th = (Get-FileHash -LiteralPath $t -Algorithm SHA256).Hash
                if ($th -ne $srcHash) {
                    $snap.AiAligned = $false
                    $snap.AiSummary = 'AI 規則：有新版待更新'
                    break
                }
            }
        }
    } catch {
        $snap.AiAligned = $false
        $snap.AiSummary = 'AI 規則：無法確認'
    }

    return [PSCustomObject]$snap
}

function Invoke-DevHubScript {
    param(
        [Parameter(Mandatory = $true)][string]$ScriptPath,
        [string[]]$Arguments = @()
    )

    if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
        throw "找不到控制中心腳本：$ScriptPath"
    }

    & $script:PowerShellHost -NoProfile -ExecutionPolicy Bypass -File $ScriptPath @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "控制中心作業失敗，結束代碼：$LASTEXITCODE"
    }
}

function Invoke-DevHubAction {
    param([Parameter(Mandatory = $true)][string]$SelectedAction)

    switch ($SelectedAction) {
        'QuickScan' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'workspace_sync_hub.ps1') @('-Action', 'QuickScan')
        }
        'SafeSync' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'workspace_sync_hub.ps1') @('-Action', 'Auto')
        }
        'AgentCheck' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'sync_codex.ps1') @('-CheckOnly')
        }
        'AgentSync' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'sync_codex.ps1') @('-Execute')
        }
        'AgentVerify' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'verify-agent-environment.ps1')
        }
        'AgyCheck' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'sync_agy_environment.ps1') @('-CheckOnly')
        }
        'AgySync' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'sync_agy_environment.ps1') @('-Execute')
        }
        'AgyExport' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'export_agy_bundle.ps1')
        }
        'Environment' {
            Invoke-DevHubScript (Join-Path $PSScriptRoot 'setup_environment_hub.ps1')
        }
        default { throw "不支援的操作：$SelectedAction" }
    }
}

function Get-MainMenuItems {
    param([int]$RepoCount = 0)
    $repoScopeText = if ($RepoCount -gt 0) { "$RepoCount 個專案" } else { '全部列管專案' }
    return @(
        [PSCustomObject]@{
            Key = '1'
            Id = 'QuickScan'
            Title = '檢查全部專案狀態'
            Badge = '只看不改'
            BadgeKind = 'safe'
            What = '快速掃描全部專案，列出哪些有修改還沒存檔、哪些有新版可拉。'
            Impact = '純查看，不會修改、覆蓋或上傳任何檔案，零風險。'
            When = '忘記哪幾個專案做到一半，或收工前想確認全部乾淨時。'
        },
        [PSCustomObject]@{
            Key = '2'
            Id = 'SafeSync'
            Title = '一鍵跟 GitHub 同步'
            Badge = '安全同步'
            BadgeKind = 'sync'
            What = '自動補下載缺少的專案、拉下最新進度，並上傳已 commit 的內容。'
            Impact = '還沒 commit 的修改會自動跳過不處理，絕不會覆蓋你的進度。'
            When = "每天開工想一次對齊 $repoScopeText，或換電腦拉最新進度時。"
        },
        [PSCustomObject]@{
            Key = '3'
            Id = 'AgentFlow'
            Title = '更新 AI 規則並健檢'
            Badge = '先看再更'
            BadgeKind = 'warn'
            What = '先列出憲法與 12 個技能的差異給你看，確認後再更新並跑綠燈健檢。'
            Impact = '只更新本機 Codex 與 Antigravity 設定，不會動到任何專案程式碼。'
            When = '剛改完 configs 裡的 AI 規則或技能，想讓這台電腦立即生效時。'
        },
        [PSCustomObject]@{
            Key = '4'
            Id = 'AdvancedMenu'
            Title = '換電腦與進階工具 ▸'
            Badge = '收在裡面'
            BadgeKind = 'muted'
            What = '收納不常用的換機搬家包匯出、新電腦套用外掛與開發工具檢查。'
            Impact = '進入次選單，不會立刻執行任何動作。'
            When = '準備換新電腦、重灌環境，或要檢查 Git／Python／.NET 是否齊全時。'
        }
    )
}

function Get-AdvancedMenuItems {
    return @(
        [PSCustomObject]@{
            Key = '1'
            Id = 'Environment'
            Title = '檢查這台電腦的開發工具'
            Badge = '工具健檢'
            BadgeKind = 'safe'
            What = '檢查 Git、Python、.NET 等開發必要工具是否安裝齊全與版本狀態。'
            Impact = '先檢查回報，只有你確認安裝時才會動到系統工具。'
            When = '新電腦剛拿到手，想確認缺了哪些開發軟體時。'
        },
        [PSCustomObject]@{
            Key = '2'
            Id = 'AgyExport'
            Title = '匯出這台電腦的搬家包 (.zip)'
            Badge = '打包備份'
            BadgeKind = 'sync'
            What = '將本機 Antigravity 外掛與設定自動去個資後，打包成可攜 .zip。'
            Impact = '只在匯出資料夾產生 .zip 檔案，不會修改本機既有設定。'
            When = '要把這台電腦的 AI 環境原封不動帶去另一台電腦之前。'
        },
        [PSCustomObject]@{
            Key = '3'
            Id = 'AgyFlow'
            Title = '新電腦套用外掛與設定'
            Badge = '先看再套'
            BadgeKind = 'warn'
            What = '先比對目前電腦缺少哪些外掛與設定，經你確認後再依清單套用。'
            Impact = '確認後會安裝清單外掛並寫入脫敏後的 Antigravity 設定檔。'
            When = '在全新電腦上還原與主力機一致的 Antigravity 環境時。'
        },
        [PSCustomObject]@{
            Key = '0'
            Id = 'Back'
            Title = '← 回到主選單'
            Badge = '返回'
            BadgeKind = 'muted'
            What = '返回 LiangHao 開發中樞主選單。'
            Impact = '無任何變更。'
            When = '處理完換機工具後隨時可按 Esc 或 0 返回。'
        }
    )
}

function Format-Badge([string]$Text, [string]$Kind, [bool]$IsSelected) {
    if (-not $script:AnsiEnabled) { return $Text }
    if ($IsSelected) {
        switch ($Kind) {
            'safe' { return Format-FgBg 130 226 176 36 59 85 $Text }
            'sync' { return Format-FgBg 132 192 246 36 59 85 $Text }
            'warn' { return Format-FgBg 245 204 128 36 59 85 $Text }
            default { return Format-FgBg 178 192 210 36 59 85 $Text }
        }
    }
    switch ($Kind) {
        'safe' { return Format-Fg 94 194 138 $Text }
        'sync' { return Format-Fg 107 163 214 $Text }
        'warn' { return Format-Fg 232 184 109 $Text }
        default { return Format-Fg 138 153 173 $Text }
    }
}

function Build-HeaderLines([int]$TotalWidth, [object]$Snapshot, [string]$SubTitle) {
    $inner = $TotalWidth - 2
    $border = { param($s) Format-Fg 74 101 131 $s }

    # 計算專案狀態膠囊
    $pending = $Snapshot.Modified + $Snapshot.Ahead + $Snapshot.Behind + $Snapshot.Missing + $Snapshot.Attention
    if ($Snapshot.Total -eq 0) {
        $repoPlain = '○ 尚未掃描專案'
        $repoStyled = Format-FgBg 178 192 210 27 54 93 $repoPlain
    } elseif ($pending -eq 0) {
        $repoPlain = "● $($Snapshot.Total) 個專案全部乾淨"
        $repoStyled = Format-FgBg 118 222 162 27 54 93 $repoPlain -Bold
    } else {
        $parts = New-Object 'System.Collections.Generic.List[string]'
        if ($Snapshot.Modified -gt 0) { $parts.Add("$($Snapshot.Modified) 有修改") }
        if ($Snapshot.Ahead -gt 0) { $parts.Add("$($Snapshot.Ahead) 待上傳") }
        if ($Snapshot.Behind -gt 0) { $parts.Add("$($Snapshot.Behind) 待拉取") }
        if ($Snapshot.Missing -gt 0) { $parts.Add("$($Snapshot.Missing) 未下載") }
        if ($Snapshot.Attention -gt 0) { $parts.Add("$($Snapshot.Attention) 需確認") }
        $repoPlain = "● $($Snapshot.Clean)/$($Snapshot.Total) 乾淨 · " + ($parts -join ' · ')
        $repoStyled = Format-FgBg 246 202 122 27 54 93 $repoPlain -Bold
    }

    $aiPlain = "● $($Snapshot.AiSummary)"
    $aiStyled = if ($Snapshot.AiAligned) {
        Format-FgBg 118 222 162 27 54 93 $aiPlain
    } else {
        Format-FgBg 246 202 122 27 54 93 $aiPlain -Bold
    }

    $titleLeft = if ([string]::IsNullOrWhiteSpace($SubTitle)) { '  LiangHao 開發中樞' } else { "  LiangHao 開發中樞 · $SubTitle" }
    $rightStatusPlain = "$repoPlain   $aiPlain  "
    $rightStatusStyled = "$repoStyled" + (Format-FgBg 168 193 223 27 54 93 '   ') + "$aiStyled" + (Format-FgBg 168 193 223 27 54 93 '  ')

    $gap1 = $inner - (Get-DisplayWidth $titleLeft) - (Get-DisplayWidth $rightStatusPlain)
    if ($gap1 -ge 2) {
        $row1Content = (Format-FgBg 248 244 236 27 54 93 $titleLeft -Bold) +
                       (Format-FgBg 248 244 236 27 54 93 (' ' * $gap1)) +
                       $rightStatusStyled
    } else {
        $clippedTitle = Pad-DisplayRight (Clip-DisplayText $titleLeft $inner) $inner
        $row1Content = Format-FgBg 248 244 236 27 54 93 $clippedTitle -Bold
    }

    $pathLine = "  工作區：$($script:DevRoot)"
    $timeLine = "更新於 $($Snapshot.ScannedAt)  "
    $gap2 = $inner - (Get-DisplayWidth $pathLine) - (Get-DisplayWidth $timeLine)
    if ($gap2 -ge 2) {
        $row2Plain = $pathLine + (' ' * $gap2) + $timeLine
    } else {
        $row2Plain = Pad-DisplayRight (Clip-DisplayText $pathLine $inner) $inner
    }
    $row2Content = Format-FgBg 168 193 223 27 54 93 $row2Plain

    $vBar = & $border '│'
    $topBorder = & $border ('╭' + ('─' * $inner) + '╮')
    $row1Line = $vBar + $row1Content + $vBar
    $row2Line = $vBar + $row2Content + $vBar
    $botBorder = & $border ('╰' + ('─' * $inner) + '╯')

    return @(
        $topBorder
        $row1Line
        $row2Line
        $botBorder
    )
}

function Build-DashboardFrame {
    param(
        [object[]]$Items,
        [int]$SelectedIndex,
        [object]$Snapshot,
        [string]$MenuHeading,
        [string]$SubTitle = '',
        [string]$FooterHint = ''
    )

    $totalWidth = Get-ConsoleWidthSafe
    $lines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($hl in (Build-HeaderLines -TotalWidth $totalWidth -Snapshot $Snapshot -SubTitle $SubTitle)) {
        $lines.Add($hl)
    }

    $selected = $Items[$SelectedIndex]
    $border = { param($s) Format-Fg 74 101 131 $s }
    $accent = { param($s) Format-BoldFg 107 163 214 $s }
    $headingFg = { param($s) Format-BoldFg 248 244 236 $s }
    $labelFg = { param($s) Format-BoldFg 232 184 109 $s }
    $bodyFg = { param($s) Format-Fg 220 227 236 $s }
    $mutedFg = { param($s) Format-Fg 138 153 173 $s }

    # 寬版雙欄 (>= 80) 或窄版單欄 (< 80)
    if ($totalWidth -ge 80) {
        $leftW = [Math]::Max(38, [int][Math]::Floor($totalWidth * 0.48))
        $rightW = $totalWidth - $leftW
        $leftInner = $leftW - 2
        $rightInner = $rightW - 2

        # 左欄內容
        $leftRows = New-Object 'System.Collections.Generic.List[string]'
        $leftRows.Add(' ' * $leftInner)
        for ($i = 0; $i -lt $Items.Count; $i++) {
            $it = $Items[$i]
            $isSel = ($i -eq $SelectedIndex)
            $badgePlain = if ($script:AnsiEnabled) { $it.Badge } else { "[$($it.Badge)]" }
            $badgeW = Get-DisplayWidth $badgePlain
            $prefix = if ($isSel) { " ▌ $($it.Key). " } else { "   $($it.Key). " }
            $titleMax = $leftInner - (Get-DisplayWidth $prefix) - $badgeW - 3
            $titleClipped = Clip-DisplayText $it.Title $titleMax
            $gap = [Math]::Max(1, $leftInner - (Get-DisplayWidth $prefix) - (Get-DisplayWidth $titleClipped) - $badgeW - 2)
            $badgeStyled = Format-Badge $badgePlain $it.BadgeKind $isSel

            if ($isSel) {
                $rowStr = (Format-FgBg 232 184 109 36 59 85 ' ▌ ' -Bold) +
                          (Format-FgBg 255 253 249 36 59 85 "$($it.Key). $titleClipped" -Bold) +
                          (Format-FgBg 255 253 249 36 59 85 (' ' * $gap)) +
                          $badgeStyled +
                          (Format-FgBg 255 253 249 36 59 85 '  ')
            } else {
                $rowStr = (Format-Fg 107 163 214 "   $($it.Key). ") +
                          (Format-Fg 220 227 236 $titleClipped) +
                          (' ' * $gap) +
                          $badgeStyled + '  '
            }
            $leftRows.Add($rowStr)
            $leftRows.Add(' ' * $leftInner)
        }

        # 若有待注意專案，放於左欄下方提示
        if ($Snapshot.Highlights.Count -gt 0) {
            $leftRows.Add('  ' + (& $mutedFg ('─' * ($leftInner - 4))) + '  ')
            $hdrNote = Pad-DisplayRight '  需要注意的專案：' $leftInner
            $leftRows.Add((Format-Fg 232 184 109 $hdrNote))
            foreach ($h in $Snapshot.Highlights) {
                $hClip = Pad-DisplayRight ('  · ' + (Clip-DisplayText $h ($leftInner - 5))) $leftInner
                $leftRows.Add((& $mutedFg $hClip))
            }
        }

        # 右欄白話說明內容
        $rightRows = New-Object 'System.Collections.Generic.List[string]'
        $textMax = $rightInner - 4
        $rightRows.Add(' ' * $rightInner)
        $rightRows.Add('  ' + (& $headingFg (Pad-DisplayRight (Clip-DisplayText $selected.Title $textMax) $textMax)) + '  ')
        $rightRows.Add('  ' + (& $mutedFg ('─' * $textMax)) + '  ')

        $sections = @(
            @('做什麼：', $selected.What),
            @('會不會改到檔案？', $selected.Impact),
            @('什麼時候用：', $selected.When)
        )
        foreach ($sec in $sections) {
            $rightRows.Add('  ' + (& $labelFg (Pad-DisplayRight $sec[0] $textMax)) + '  ')
            foreach ($wl in (Wrap-DisplayText $sec[1] $textMax)) {
                $rightRows.Add('  ' + (& $bodyFg (Pad-DisplayRight $wl $textMax)) + '  ')
            }
            $rightRows.Add(' ' * $rightInner)
        }

        $bodyHeight = [Math]::Max($leftRows.Count, $rightRows.Count)
        while ($leftRows.Count -lt $bodyHeight) { $leftRows.Add(' ' * $leftInner) }
        while ($rightRows.Count -lt $bodyHeight) { $rightRows.Add(' ' * $rightInner) }

        $lTitle = " $MenuHeading "
        $rTitle = ' 白話說明 '
        $lTop = (& $border '╭──') + (& $accent $lTitle) + (& $border (('─' * [Math]::Max(1, $leftInner - 2 - (Get-DisplayWidth $lTitle))) + '╮'))
        $rTop = (& $border '╭──') + (& $accent $rTitle) + (& $border (('─' * [Math]::Max(1, $rightInner - 2 - (Get-DisplayWidth $rTitle))) + '╮'))
        $lines.Add($lTop + $rTop)

        for ($r = 0; $r -lt $bodyHeight; $r++) {
            $lines.Add((& $border '│') + $leftRows[$r] + (& $border '│') + (& $border '│') + $rightRows[$r] + (& $border '│'))
        }

        $lBot = & $border ('╰' + ('─' * $leftInner) + '╯')
        $rBot = & $border ('╰' + ('─' * $rightInner) + '╯')
        $lines.Add($lBot + $rBot)
    } else {
        # 窄視窗單欄模式（不破框）
        $inner = $totalWidth - 2
        $topTitle = " $MenuHeading "
        $lines.Add((& $border '╭──') + (& $accent $topTitle) + (& $border (('─' * [Math]::Max(1, $inner - 2 - (Get-DisplayWidth $topTitle))) + '╮')))
        for ($i = 0; $i -lt $Items.Count; $i++) {
            $it = $Items[$i]
            $isSel = ($i -eq $SelectedIndex)
            $rowPlain = if ($isSel) { " ▌ $($it.Key). $($it.Title)  [$($it.Badge)]" } else { "   $($it.Key). $($it.Title)  [$($it.Badge)]" }
            $rowClip = Pad-DisplayRight (Clip-DisplayText $rowPlain $inner) $inner
            $rowStyled = if ($isSel) { Format-FgBg 255 253 249 36 59 85 $rowClip -Bold } else { & $bodyFg $rowClip }
            $lines.Add((& $border '│') + $rowStyled + (& $border '│'))
        }
        $lines.Add((& $border ('├' + ('─' * $inner) + '┤')))
        foreach ($wl in (Wrap-DisplayText "說明：$($selected.What)" ($inner - 4))) {
            $lines.Add((& $border '│') + '  ' + (& $bodyFg (Pad-DisplayRight $wl ($inner - 4))) + '  ' + (& $border '│'))
        }
        foreach ($wl in (Wrap-DisplayText "影響：$($selected.Impact)" ($inner - 4))) {
            $lines.Add((& $border '│') + '  ' + (& $labelFg (Pad-DisplayRight $wl ($inner - 4))) + '  ' + (& $border '│'))
        }
        $lines.Add((& $border ('╰' + ('─' * $inner) + '╯')))
    }

    $footerText = if (-not [string]::IsNullOrWhiteSpace($FooterHint)) {
        $FooterHint
    } else {
        ' [↑↓] 移動   [Enter] 執行   [數字鍵] 直達   [R] 重掃狀態   [Q] 離開'
    }
    $lines.Add((& $mutedFg (Clip-DisplayText $footerText $totalWidth)))
    return ($lines -join "`r`n")
}

function Write-SectionBanner([string]$Title, [string]$Subtitle, [string]$Tone = 'info') {
    $w = Get-ConsoleWidthSafe
    $inner = $w - 2
    $border = { param($s) Format-Fg 74 101 131 $s }
    $titleLine = Pad-DisplayRight (Clip-DisplayText "  $Title" $inner) $inner
    $subLine = Pad-DisplayRight (Clip-DisplayText "  $Subtitle" $inner) $inner
    $bg = switch ($Tone) {
        'ok' { @(28, 78, 56) }
        'warn' { @(96, 68, 22) }
        'err' { @(108, 36, 44) }
        default { @(27, 54, 93) }
    }
    Write-Host ''
    Write-Host (& $border ('╭' + ('─' * $inner) + '╮'))
    Write-Host ((& $border '│') + (Format-FgBg 248 244 236 $bg[0] $bg[1] $bg[2] $titleLine -Bold) + (& $border '│'))
    if (-not [string]::IsNullOrWhiteSpace($Subtitle)) {
        Write-Host ((& $border '│') + (Format-FgBg 215 228 242 $bg[0] $bg[1] $bg[2] $subLine) + (& $border '│'))
    }
    Write-Host (& $border ('╰' + ('─' * $inner) + '╯'))
    Write-Host ''
}

function Read-YesNoConfirmation([string]$PromptText) {
    Write-Host ''
    Write-Host (Format-BoldFg 232 184 109 "  ▸ $PromptText")
    Write-Host (Format-Fg 138 153 173 '    按 [Y] 確定執行，按其他任意鍵取消返回...')
    if ([Console]::IsInputRedirected) {
        $ans = Read-Host '請輸入 Y 確認（其他鍵取消）'
        return ($ans.Trim().ToUpperInvariant() -eq 'Y')
    }
    $key = [Console]::ReadKey($true)
    return ($key.Key -eq [ConsoleKey]::Y)
}

function Wait-ReturnToMenu {
    Write-Host ''
    Write-Host (Format-Fg 138 153 173 '  按任意鍵回到開發中樞選單...')
    if ([Console]::IsInputRedirected) {
        [void](Read-Host)
    } else {
        [void][Console]::ReadKey($true)
    }
}

function Invoke-GuidedAgentFlow {
    Write-SectionBanner -Title '更新 AI 助手規則並檢查健康（步驟 1/2：先預覽差異）' -Subtitle '只先比對 Codex 與 Antigravity 設定差異，確認前不會修改任何檔案。'
    Invoke-DevHubAction -SelectedAction 'AgentCheck'
    if (Read-YesNoConfirmation '要將上方規則與 12 個技能正式同步到這台電腦嗎？') {
        Write-SectionBanner -Title '步驟 2/2：正式部署並執行環境綠燈驗證' -Subtitle '同步至 Codex 與 Antigravity，完成後自動跑 verify-agent-environment。'
        Invoke-DevHubAction -SelectedAction 'AgentSync'
        Write-Host ''
        Invoke-DevHubAction -SelectedAction 'AgentVerify'
        Write-SectionBanner -Title '✓ AI 規則同步與健康檢查已全數通過' -Subtitle 'Codex 與 Antigravity 已對齊最新版本。' -Tone 'ok'
    } else {
        Write-SectionBanner -Title '已取消更新，沒有修改任何設定' -Subtitle '本機環境維持原狀。' -Tone 'warn'
    }
}

function Invoke-GuidedAgyFlow {
    Write-SectionBanner -Title '新電腦套用 Antigravity 外掛與設定（步驟 1/2：先預覽差異）' -Subtitle '先比對本機與公開清單的差異，確認前不會安裝或改寫設定。'
    Invoke-DevHubAction -SelectedAction 'AgyCheck'
    if (Read-YesNoConfirmation '確定要依公開清單套用外掛與脫敏設定嗎？') {
        Write-SectionBanner -Title '步驟 2/2：套用外掛與設定中' -Subtitle '正在依 configs/agy-plugins.json 與脫敏範本執行同步...'
        Invoke-DevHubAction -SelectedAction 'AgySync'
        Write-SectionBanner -Title '✓ Antigravity 外掛與設定套用完成' -Subtitle '可重新開啟 Antigravity 確認外掛狀態。' -Tone 'ok'
    } else {
        Write-SectionBanner -Title '已取消套用，沒有做任何變更' -Subtitle '本機設定維持原狀。' -Tone 'warn'
    }
}

function Read-MenuSelection {
    param(
        [object[]]$Items,
        [ref]$SelectedIndexRef,
        [object]$Snapshot,
        [string]$MenuHeading,
        [string]$SubTitle = '',
        [string]$FooterHint = '',
        [switch]$AllowBack
    )

    if ([Console]::IsInputRedirected) {
        $frame = Build-DashboardFrame -Items $Items -SelectedIndex $SelectedIndexRef.Value -Snapshot $Snapshot -MenuHeading $MenuHeading -SubTitle $SubTitle -FooterHint $FooterHint
        Write-Host $frame
        $raw = Read-Host '請輸入選項數字（或 Q 離開）'
        if ($null -eq $raw) { return 'QUIT' }
        $t = $raw.Trim().ToUpperInvariant()
        if ($t -eq 'Q') { return 'QUIT' }
        if ($t -eq 'R') { return 'REFRESH' }
        foreach ($it in $Items) {
            if ($it.Key -eq $t) { return $it.Id }
        }
        return 'NONE'
    }

    try { Clear-Host } catch {}
    $prevCursorVisible = $true
    try {
        $prevCursorVisible = [Console]::CursorVisible
        [Console]::CursorVisible = $false
    } catch {}

    try {
        while ($true) {
            $frame = Build-DashboardFrame -Items $Items -SelectedIndex $SelectedIndexRef.Value -Snapshot $Snapshot -MenuHeading $MenuHeading -SubTitle $SubTitle -FooterHint $FooterHint
            try { [Console]::SetCursorPosition(0, 0) } catch {}
            [Console]::Write($frame)

            $keyInfo = [Console]::ReadKey($true)
            switch ($keyInfo.Key) {
                'UpArrow' {
                    $SelectedIndexRef.Value = ($SelectedIndexRef.Value - 1 + $Items.Count) % $Items.Count
                }
                'DownArrow' {
                    $SelectedIndexRef.Value = ($SelectedIndexRef.Value + 1) % $Items.Count
                }
                'Enter' {
                    return $Items[$SelectedIndexRef.Value].Id
                }
                'Escape' {
                    if ($AllowBack) { return 'Back' }
                    return 'QUIT'
                }
                default {
                    $ch = ([string]$keyInfo.KeyChar).ToUpperInvariant()
                    if ($ch -eq 'Q') { return 'QUIT' }
                    if ($ch -eq 'R') { return 'REFRESH' }
                    for ($i = 0; $i -lt $Items.Count; $i++) {
                        if ($Items[$i].Key -eq $ch) {
                            $SelectedIndexRef.Value = $i
                            return $Items[$i].Id
                        }
                    }
                }
            }
        }
    } finally {
        try { [Console]::CursorVisible = $prevCursorVisible } catch {}
    }
}

# 非選單 CLI 直接執行模式（保留 100% 既有腳本與測試相容性）
if ($Action -ne 'Menu') {
    Invoke-DevHubAction -SelectedAction $Action
    exit 0
}

# 預覽模式（供單幀驗證排版與雙版本相容測試使用）
if ($PreviewOnly) {
    $snap = Get-QuickDashboardSnapshot
    $items = Get-MainMenuItems -RepoCount $snap.Total
    $frame = Build-DashboardFrame -Items $items -SelectedIndex 0 -Snapshot $snap -MenuHeading '日常操作選單'
    Write-Host $frame
    exit 0
}

# 互動式雙欄儀表板主迴圈
if (-not [Console]::IsInputRedirected) {
    try { Clear-Host } catch {}
}
$snapshot = Get-QuickDashboardSnapshot -ShowProgress
$advItems = Get-AdvancedMenuItems
$mainIdx = 0
$advIdx = 0

while ($true) {
    $mainItems = Get-MainMenuItems -RepoCount $snapshot.Total
    $pick = Read-MenuSelection -Items $mainItems -SelectedIndexRef ([ref]$mainIdx) -Snapshot $snapshot -MenuHeading '日常操作選單'
    if ($pick -eq 'QUIT') {
        try { Clear-Host } catch {}
        Write-Host (Format-Fg 107 163 214 '已離開 LiangHao 開發中樞。')
        break
    }
    if ($pick -eq 'REFRESH') {
        try { Clear-Host } catch {}
        $snapshot = Get-QuickDashboardSnapshot -ShowProgress
        continue
    }
    if ($pick -eq 'NONE') { continue }

    if ($pick -eq 'AdvancedMenu') {
        while ($true) {
            $advPick = Read-MenuSelection -Items $advItems -SelectedIndexRef ([ref]$advIdx) -Snapshot $snapshot -MenuHeading '換電腦與進階工具' -SubTitle '進階工具' -FooterHint ' [↑↓] 移動   [Enter] 執行   [1-3] 直達   [Esc / 0] 回主選單' -AllowBack
            if ($advPick -eq 'Back' -or $advPick -eq 'QUIT') { break }
            if ($advPick -eq 'REFRESH') {
                $snapshot = Get-QuickDashboardSnapshot
                continue
            }
            if ($advPick -eq 'NONE') { continue }

            try { Clear-Host } catch {}
            try {
                switch ($advPick) {
                    'Environment' {
                        Write-SectionBanner -Title '檢查這台電腦的開發工具' -Subtitle '檢查 Git、Python、.NET 與開發環境狀態。'
                        Invoke-DevHubAction -SelectedAction 'Environment'
                    }
                    'AgyExport' {
                        Write-SectionBanner -Title '匯出本機脫敏搬家包 (.zip)' -Subtitle '正在打包外掛與設定，原始設定不會被改動。'
                        Invoke-DevHubAction -SelectedAction 'AgyExport'
                        Write-SectionBanner -Title '✓ 換機搬家包匯出完成' -Subtitle '請查看上方輸出之 .zip 檔案位置。' -Tone 'ok'
                    }
                    'AgyFlow' {
                        Invoke-GuidedAgyFlow
                    }
                }
            } catch {
                Write-SectionBanner -Title '✕ 作業未完成' -Subtitle $_.Exception.Message -Tone 'err'
            }
            Wait-ReturnToMenu
            $snapshot = Get-QuickDashboardSnapshot
        }
        continue
    }

    try { Clear-Host } catch {}
    try {
        switch ($pick) {
            'QuickScan' {
                Write-SectionBanner -Title '檢查全部專案狀態（只看不改）' -Subtitle '快速掃描全部專案本機狀態，不會修改任何檔案。'
                Invoke-DevHubAction -SelectedAction 'QuickScan'
                Write-SectionBanner -Title '✓ 專案狀態掃描完成' -Subtitle '若有「未提交」專案，建議由 AI 或 Git 手動處理後再同步。' -Tone 'ok'
            }
            'SafeSync' {
                Write-SectionBanner -Title '一鍵跟 GitHub 安全同步全部專案' -Subtitle '自動拉取新版與上傳已存檔進度；未存檔專案會直接跳過。'
                Invoke-DevHubAction -SelectedAction 'SafeSync'
                Write-SectionBanner -Title '✓ 全部專案安全同步完成' -Subtitle '頂部儀表板將於返回選單時自動更新。' -Tone 'ok'
            }
            'AgentFlow' {
                Invoke-GuidedAgentFlow
            }
        }
    } catch {
        Write-SectionBanner -Title '✕ 作業未完成' -Subtitle $_.Exception.Message -Tone 'err'
    }
    Wait-ReturnToMenu
    $snapshot = Get-QuickDashboardSnapshot
}
