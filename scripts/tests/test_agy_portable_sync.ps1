# UTF-8 Compatibility
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Off

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$homeRepo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $homeRepo 'scripts\lib\bootstrap.ps1')
. (Join-Path $homeRepo 'scripts\lib\agy-environment.ps1')

$passCount = 0
$failCount = 0

function Report-Test([string]$Name, [bool]$Ok, [string]$Detail) {
    if ($Ok) {
        $script:passCount++
        Write-Host "  [PASS] $Name : $Detail" -ForegroundColor Green
    } else {
        $script:failCount++
        Write-Host "  [FAIL] $Name : $Detail" -ForegroundColor Red
    }
}

Write-Host '=================================================================' -ForegroundColor Cyan
Write-Host '  AGY 可攜搬家與設定同步 (A+B) 自動化測試' -ForegroundColor Cyan
Write-Host '=================================================================' -ForegroundColor Cyan

$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('agy-portable-test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    # 1. 測試 Get-SanitizedAgyConfig 脫敏過濾個人路徑、主機名與 OAuth 來源紀錄
    $dirtyObj = [PSCustomObject]@{
        plugins = [PSCustomObject]@{
            'agy-fast' = [PSCustomObject]@{ enabled = $true }
            'gdrive'   = [PSCustomObject]@{
                installedFrom = [PSCustomObject]@{ id = 'antigravity-plugins-official/plugin/gdrive' }
            }
        }
        sidecars = [PSCustomObject]@{
            'agy-cockpit/agy-cockpit' = [PSCustomObject]@{ projectId = 'abc'; schemaVersion = 1 }
        }
        userSettings = [PSCustomObject]@{
            remoteControlEnabled  = $true
            remoteControlHostname = 'secret-pc-host'
            permissionPreset      = 'AGENT_PERMISSION_PRESET_TURBO'
            globalPermissionGrants = [PSCustomObject]@{
                allow = @(
                    'command(C:\Users\alice\AppData\Local\Programs\Python\Python314\python.exe)',
                    'command(D:\Work\tools\helper.ps1)',
                    'command("C:\Program Files\Demo\tool.exe" --flag)',
                    'command(python "D:/scripts/run.py")',
                    'command(\\fileserver\share\run.exe)',
                    'command(/home/bob/bin/tool)',
                    'command(.\python-embed\python.exe)',
                    'command(git status)'
                )
            }
        }
    }
    $clean = Get-SanitizedAgyConfig $dirtyObj
    $cleanJson = $clean | ConvertTo-Json -Depth 10
    $sanitizeOk = (-not ($cleanJson -match 'secret-pc-host')) -and
                  (-not ($cleanJson -match 'C:\\\\Users\\\\alice')) -and
                  (-not ($cleanJson -match 'D:\\\\Work|D:/scripts|fileserver|/home/bob')) -and
                  (-not ($cleanJson -match '"projectId"')) -and
                  (-not ($cleanJson -match 'installedFrom')) -and
                  ($clean['userSettings']['remoteControlEnabled'] -eq $false) -and
                  (@($clean['userSettings']['globalPermissionGrants']['allow']).Count -eq 2)
    Report-Test '1. 脫敏過濾測試' $sanitizeOk '已移除本機路徑（含 D:\、引號、參數、UNC）、projectId、主機名與 installedFrom，保留可攜規則'

    # 2. 測試 Merge-AgyConfig 保留新電腦既有憑證與去重白名單
    $targetExisting = [PSCustomObject]@{
        plugins = [PSCustomObject]@{
            'gdrive' = [PSCustomObject]@{
                installedFrom = [PSCustomObject]@{ id = 'antigravity-plugins-official/plugin/gdrive'; version = '0.0.11' }
            }
        }
        userSettings = [PSCustomObject]@{
            remoteControlEnabled          = $true
            remoteControlHostname         = 'new-pc-host'
            enableTerminalSandbox         = $true
            nonWorkspaceFileAccessPolicy  = 'AGENT_SETTING_POLICY_DENY'
            globalPermissionGrants = [PSCustomObject]@{
                allow = @('command(git status)', 'command(npm test)')
            }
        }
    }
    $looserTemplate = Convert-PsObjectToOrderedTable $clean
    $looserTemplate['userSettings']['enableTerminalSandbox'] = $false
    $looserTemplate['userSettings']['nonWorkspaceFileAccessPolicy'] = 'AGENT_SETTING_POLICY_ALLOW'
    $merged = Merge-AgyConfig -BaseConfig $targetExisting -TemplateConfig $looserTemplate
    $mergedAllow = @($merged['userSettings']['globalPermissionGrants']['allow'])
    $mergeOk = ($merged['plugins']['gdrive']['installedFrom']['version'] -eq '0.0.11') -and
               ($merged['plugins']['agy-fast']['enabled'] -eq $true) -and
               ($merged['userSettings']['remoteControlHostname'] -eq 'new-pc-host') -and
               ($merged['userSettings']['enableTerminalSandbox'] -eq $true) -and
               ($merged['userSettings']['nonWorkspaceFileAccessPolicy'] -eq 'AGENT_SETTING_POLICY_DENY') -and
               ($mergedAllow.Count -eq 3) -and
               ($merged['userSettings']['permissionPreset'] -eq 'AGENT_PERMISSION_PRESET_TURBO')
    Report-Test '2. 設定安全合併測試' $mergeOk '保留既有外掛來源、新機主機名與較嚴格安全開關，白名單去重且不覆蓋'

    # 3. 測試 export_agy_bundle.ps1 隔離匯出（含脫敏快照、本地外掛與略過 install_meta.json）
    $mockOldProfile = Join-Path $tempRoot 'old-pc'
    $oldPlugins = Join-Path $mockOldProfile '.gemini\config\plugins'
    $oldCockpit = Join-Path $oldPlugins 'agy-cockpit'
    $oldGdrive = Join-Path $oldPlugins 'gdrive'
    New-Item -ItemType Directory -Path $oldCockpit, $oldGdrive -Force | Out-Null
    Write-OrderedTableAsJson -Path (Join-Path $mockOldProfile '.gemini\config\config.json') -Data $dirtyObj
    [IO.File]::WriteAllText((Join-Path $oldCockpit 'plugin.json'), '{"name":"agy-cockpit"}', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $oldCockpit 'install_meta.json'), '{"repoRoot":"C:/Users/alice/secret"}', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $oldGdrive 'plugin.json'), '{"name":"gdrive"}', [Text.UTF8Encoding]::new($false))

    $exportDir = Join-Path $tempRoot 'exports'
    $exportScript = Join-Path $homeRepo 'scripts\export_agy_bundle.ps1'
    & $exportScript -ProfileRoot $mockOldProfile -OutputDir $exportDir | Out-Null
    $zipFile = Get-ChildItem -LiteralPath $exportDir -Filter 'agy-portable-bundle-*.zip' -File | Select-Object -First 1
    $unzipped = Join-Path $tempRoot 'unzipped'
    if ($zipFile) {
        Expand-Archive -LiteralPath $zipFile.FullName -DestinationPath $unzipped -Force
    }
    $hasScripts = (Test-Path (Join-Path $unzipped '新電腦一鍵安裝.ps1')) -and (Test-Path (Join-Path $unzipped '0_新電腦一鍵安裝.bat'))
    $hasCockpit = Test-Path (Join-Path $unzipped 'plugins\agy-cockpit\plugin.json')
    $noMeta = -not (Test-Path (Join-Path $unzipped 'plugins\agy-cockpit\install_meta.json'))
    $noMarketplaceDuplicate = -not (Test-Path (Join-Path $unzipped 'plugins\gdrive'))
    $snapText = if (Test-Path (Join-Path $unzipped 'config\agy-config.sanitized.json')) {
        [IO.File]::ReadAllText((Join-Path $unzipped 'config\agy-config.sanitized.json'), [Text.UTF8Encoding]::new($false))
    } else { '' }
    $snapClean = (-not [string]::IsNullOrWhiteSpace($snapText)) -and (-not ($snapText -match 'secret-pc-host')) -and (-not ($snapText -match 'alice'))
    Report-Test '3. 搬家包匯出隔離測試' ($hasScripts -and $hasCockpit -and $noMeta -and $noMarketplaceDuplicate -and $snapClean) '正確打包本地外掛與開工腳本、略過 Marketplace 重複包及個人路徑'

    # 4. 測試 sync_agy_environment.ps1 -CheckOnly 唯讀不寫入、-Execute 套用隔離 Profile
    $mockNewProfile = Join-Path $tempRoot 'new-pc'
    New-Item -ItemType Directory -Path $mockNewProfile -Force | Out-Null
    $syncScript = Join-Path $homeRepo 'scripts\sync_agy_environment.ps1'

    & $syncScript -CheckOnly -ProfileRoot $mockNewProfile -BundlePluginsDir (Join-Path $unzipped 'plugins') -ConfigPath (Join-Path $unzipped 'config\agy-config.sanitized.json') | Out-Null
    $checkOnlyDidNotWrite = -not (Test-Path (Join-Path $mockNewProfile '.gemini\config\config.json'))
    Report-Test '4. Sync -CheckOnly 唯讀測試' $checkOnlyDidNotWrite '-CheckOnly 未建立任何目標設定檔'

    & $syncScript -Execute -SkipPlugins -ProfileRoot $mockNewProfile -ConfigPath (Join-Path $unzipped 'config\agy-config.sanitized.json') | Out-Null
    # 再驗證一次含 BundlePluginsDir 的執行（在隔離測試跳過需要真 agy CLI 的 marketplace/git，僅測 bundle+config）
    $newConfigPath = Join-Path $mockNewProfile '.gemini\config\config.json'
    $newConfigLoaded = Read-JsonAsOrderedTable $newConfigPath
    $execOk = (Test-Path -LiteralPath $newConfigPath) -and ($newConfigLoaded['userSettings']['permissionPreset'] -eq 'AGENT_PERMISSION_PRESET_TURBO')
    Report-Test '5. Sync -Execute 寫入設定測試' $execOk '成功於隔離設定目錄合併寫入脫敏設定'

    # 5. 測試 dev-hub.ps1 與中央清單結構完整
    $manifest = Read-JsonAsOrderedTable (Join-Path $homeRepo 'configs\agy-plugins.json')
    $template = Read-JsonAsOrderedTable (Join-Path $homeRepo 'configs\agy-config.template.json')
    $templateStr = $template | ConvertTo-Json -Depth 10
    $devHubRaw = [IO.File]::ReadAllText((Join-Path $homeRepo 'scripts\dev-hub.ps1'), [Text.UTF8Encoding]::new($false))
    $identityPatterns = [System.Collections.Generic.List[string]]::new()
    foreach ($val in @($env:USERNAME, $env:COMPUTERNAME)) {
        if (-not [string]::IsNullOrWhiteSpace($val) -and $val.Length -ge 3) {
            $identityPatterns.Add([regex]::Escape($val))
        }
    }
    $hasLocalIdentity = ($identityPatterns.Count -gt 0) -and ($templateStr -match ('(?i)(?<![A-Za-z0-9_-])(' + ($identityPatterns -join '|') + ')(?![A-Za-z0-9_-])'))
    $hasUnsafeTemplate = ($templateStr -match '(?i)[A-Za-z]:\\\\Users\\\\') -or
                         ($templateStr -match '"projectId"\s*:') -or
                         ($templateStr -match 'command\((?:git commit|git checkout|cmd\.exe /c run\.bat|Invoke-WebRequest)\)') -or
                         ($template['userSettings']['enableTerminalSandbox'] -ne $true)
    $centralOk = (@($manifest['plugins']).Count -ge 14) -and
                 (-not $hasLocalIdentity) -and
                 (-not $hasUnsafeTemplate) -and
                 ($devHubRaw -match "'AgyCheck'") -and ($devHubRaw -match "'AgySync'") -and ($devHubRaw -match "'AgyExport'")
    Report-Test '6. 中樞清單與範本潔淨度測試' $centralOk 'agy-plugins.json 完整、範本無本機身分／projectId／高危預設權限、dev-hub 選單整合完成'
    # 6. 測試 export_agy_bundle.ps1 -IncludeConversations（含超過 Windows MAX_PATH 260 字元的長路徑壓縮與還原）
    $mockAgyData = Join-Path $mockOldProfile '.gemini\antigravity'
    $longRelDir = 'brain\de153c76-9ec5-47b4-8d03-b969cfe6d1d7\scratch\dry_run_231_tmp\fake_app\resources\app.asar.unpacked\node_modules\chrome-devtools-mcp\build\src\third_party\issue-descriptions'
    $longLeafName = 'CoepCoopSandboxedIframeCannotNavigateToCoopPage.md'
    $longFullDir = Join-Path $mockAgyData $longRelDir
    $longFullFile = '\\?\' + (Join-Path $longFullDir $longLeafName)
    New-Item -ItemType Directory -Path (Join-Path $mockAgyData 'conversations') -Force | Out-Null
    [void](New-Item -ItemType Directory -Path ('\\?\' + $longFullDir) -Force)
    [IO.File]::WriteAllText((Join-Path $mockAgyData 'conversations\sample.pb'), 'conv', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText($longFullFile, 'long-path-content', [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText((Join-Path $mockAgyData 'conversation_summaries.db'), 'sqlite', [Text.UTF8Encoding]::new($false))
    $convExportDir = Join-Path $tempRoot 'conv-exports'
    & $exportScript -ProfileRoot $mockOldProfile -OutputDir $convExportDir -IncludeConversations -Force | Out-Null
    $convZipFile = Get-ChildItem -LiteralPath $convExportDir -Filter 'agy-conversations-*.zip' -File | Select-Object -First 1
    $convUnzipped = Join-Path $tempRoot 'conv-unzipped'
    $longZipScript = Join-Path $homeRepo 'scripts\lib\longpath_zip.py'
    if ($convZipFile) {
        & python $longZipScript unpack $convZipFile.FullName $convUnzipped
    }
    $restoredLongFile = '\\?\' + (Join-Path (Join-Path $convUnzipped $longRelDir) $longLeafName)
    $convOk = ($null -ne $convZipFile) -and
              (Test-Path -LiteralPath (Join-Path $convUnzipped 'conversations\sample.pb')) -and
              (Test-Path -LiteralPath $restoredLongFile) -and
              (Test-Path -LiteralPath (Join-Path $convUnzipped 'conversation_summaries.db'))
    Report-Test '7. 對話紀錄冷備份壓縮測試' $convOk 'export_agy_bundle.ps1 -IncludeConversations 與 longpath_zip.py 可正常封存及還原 >260 字元長路徑'

    # 7. 測試無 agy CLI 時：Marketplace 外掛優雅提醒不中斷，且自帶 setup.cjs 的本地 Git 外掛可 fallback 安裝並完成 config 合併
    $mockNoCliProfile = Join-Path $tempRoot 'no-cli-pc'
    $mockNoCliPlugins = Join-Path $mockNoCliProfile '.gemini\config\plugins'
    New-Item -ItemType Directory -Path $mockNoCliPlugins -Force | Out-Null
    foreach ($p in @($manifest['plugins'])) {
        if ([string]$p['sourceType'] -eq 'git') {
            New-Item -ItemType Directory -Path (Join-Path $mockNoCliPlugins ([string]$p['name'])) -Force | Out-Null
        }
    }
    $noCliOut = (& $syncScript -Execute -ProfileRoot $mockNoCliProfile -ConfigPath (Join-Path $homeRepo 'configs\agy-config.template.json')) -join "`n"
    $noCliConfigLoaded = Read-JsonAsOrderedTable (Join-Path $mockNoCliProfile '.gemini\config\config.json')
    $noCliOk = ($noCliOut -match 'Plugins Manager 手動點擊安裝') -and
               ($noCliOut -match 'egm@antigravity-plugins-official') -and
               ($noCliConfigLoaded['userSettings']['voiceName'] -eq 'Fola')
    Report-Test '8. 無 agy CLI 雲端同步降級測試' $noCliOk '無 agy CLI 時不因商店外掛中斷，改列手動清單並順利完成設定範本合併'
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        $longZipCleanup = Join-Path $homeRepo 'scripts\lib\longpath_zip.py'
        if ((Get-Command 'python' -ErrorAction SilentlyContinue) -and (Test-Path -LiteralPath $longZipCleanup -PathType Leaf)) {
            & python $longZipCleanup rmtree $tempRoot
        } else {
            Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Write-Host '-----------------------------------------------------------------' -ForegroundColor Cyan
Write-Host "測試結果統計：通過 $passCount / 失敗 $failCount (共 $($passCount + $failCount) 項)" -ForegroundColor $(if ($failCount -eq 0) { 'Green' } else { 'Red' })
Write-Host '=================================================================' -ForegroundColor Cyan

if ($failCount -gt 0) { exit 1 } else { exit 0 }
