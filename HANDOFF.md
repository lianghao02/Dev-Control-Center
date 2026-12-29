# HANDOFF

## 核心元資料 (Metadata)
- **Repository**：lianghao02/Dev-Control-Center
- **Branch**：main
- **Commit SHA**：`f4ed658`（接續提交本次 `dev-hub.ps1` 雙欄終端儀表板改版並推送至 `origin/main`）
- **Skill Version**：v1.0.0
- **Task Type**：IMPROVE / FIX / HANDOFF
- **Local Path Hint**：00_Dev-Control-Center

---

## 目前狀態
`scripts/dev-hub.ps1` 24-bit 雙欄終端儀表板改版、`0_開發中樞.bat` 與 `scripts/workspace_sync_hub.ps1` 修補，以及全域憲法 v8.13 偵錯與診斷日誌規範（`f4ed658`）皆已完成驗證、部署與提交推送；全工作區 20 個受管專案已與 GitHub 遠端完成對齊。

## 本輪已完成與異動（2026-12-28～29 憲法 v8.13 ＋ 開發中樞儀表板改版交付）
- **全域憲法 v8.13 與診斷日誌規範（`f4ed658`）**：強化改動畫面／執行期邏輯後之強制執行後自檢、新增先取證禁盲猜與禁空吞例外原則、於 `lianghao-playbook` 新增 `references/diagnostics-and-logging.md` 跨平台（Web／Python／C#）輕量診斷黑盒子與脫敏規範，並透過 `sync_codex.ps1 -Execute` 同步至本機 Codex／Antigravity 雙端。
- **開發中樞終端儀表板改版與細節修補（本筆提交）**：
  - **介面與操作減法**：首頁簡化為「3 個日常項目（檢查專案狀態／一鍵安全同步／先看差異再更新 AI 規則並健檢）＋ 1 個進階夾（檢查電腦工具／匯出搬家包／新電腦套用外掛）」，全白話說明「做什麼／會不會改到檔案／什麼時候用」，移除 `-CheckOnly`、`-Execute` 等工程字眼。
  - **視覺與效能升級**：採用 24-bit 日系鋼筆藍墨柔配色（Win11/Win10 PS 5.1 自動啟用 VT100 處理、不支援時優雅退回純文字）、精準 CJK 寬字元框線對齊、寬視窗雙欄／窄視窗單欄自適應、頂部即時 20 倉與 AI 規則狀態列（8 執行緒 `RunspacePool` 平行掃描＋啟動即時進度條）、零閃爍原地重繪與結束自動還原游標。
  - **啟動器與同步清單細節修補**：移除 `0_開發中樞.bat` 的 UTF-8 BOM（消除 Windows `cmd.exe` 的 `嚜濃echo off` 亂碼報錯）；修正 `scripts/workspace_sync_hub.ps1` 中 `[未標註]` 寬字元造成的欄位錯位，並統一分隔線與白話中文狀態摘要。
  - **向下相容**：完整保留 `-Action` CLI 參數（含既有 9 項與新增 `AgentVerify`）及 `-PreviewOnly` 單幀驗收模式；兩支 `.ps1` 皆維持單一含 BOM UTF-8 編碼。
- **全工作區 GitHub 雙向同步**：快轉拉取 `19_DesktopFramesPlus` 至 `d9e27fc`，全 20 個受管專案與遠端對齊。

## 前次已完成（2026-12-21 全生態系健檢三批施工，已全部推送）
1. **第一批（急修安全與壞檔）**：
   - 修復 `document-to-markdown/scripts/convert.ps1` 與 `install.ps1` 雙重 UTF-8 BOM 語法崩潰（改為單一含 BOM UTF-8，通過 PS 5.1／PS 7.7.1 語法解析），修正 `document-to-markdown/SKILL.md` 相對路徑與 `release-gate.md`（現整併至 `release-and-changelog.md`）工作目錄。
   - 收緊 `configs/agy-config.template.json`（剝除 3 組 `sidecars.*.projectId`、啟用 `enableTerminalSandbox: true`、移除 5 項過度放寬開關與危險 `allow` 指令）；強化 `scripts/lib/agy-environment.ps1`（擴大脫敏規則至任意固定磁碟／引號／參數／UNC／家目錄、剝除 `projectId`、合併保留既有安全開關）；移除 `test_agy_portable_sync.ps1` 寫死的個人帳號／機名。
   - 補強 `verify-agent-environment.ps1`（`mcp_config.json` 與 `Node.js`，並修復 PS 5.1 管線取首行導致 `$LASTEXITCODE = -1` 問題）、`check_skill_contracts.py`（`.ps1` 單一 BOM 與語法解析、泛化跨 Skill 引用）、`session-handoff.mjs`（loopback 白名單）與 `session-health-guard.mjs`（`/compact` 同步重算輪數／步數基準解除滿 25 輪鎖死紅燈）。
2. **第二批（Skill `15 → 12` 整併瘦身＋大陸用語清零＋觸發邊界統一）**：
   - Skills 15 ➜ **12**、檔案 103 ➜ **40**、部署目標 29 ➜ **23**、> 8 KB 截斷檔 7 ➜ **0**（最高 7,489 B）。
   - `project-planning`、`project-readiness-check`、`release-notes` 併入 `lianghao-development`（壓平為 8 檔）；UI／遊戲風正文歸還 `product-design`（5 檔）；`lianghao-playbook` 拆解瘦身（7 檔）並補齊實戰觸發詞；`game-design` 拆附錄（2 檔）；三大領域套件去碎片化（52 ➜ 8 檔）；`document-to-markdown` 補公務資料分流。
   - 升級 `configs/AGENTS.md` 至 **v8.12**（補公務案件資料隔離紅線、對話切換分段與 Codex 輪數參考）、更新 `skills-manifest.json`、`00_Dev-Control-Center/AGENTS.md`、`verify-agent-environment.ps1` 與 `agy-plugins.json`；`configs/skills` 與憲法大陸用語歸零。
3. **第三批（跨專案漂移與 `13_Project-Hub` 版本對齊）**：
   - `13_Project-Hub` 同步 4 個落後作品版本（`04` `v2.6.1`、`07` `V2.3.1`、`09` `v4.9.0`、`23` `v1.3.3`）並重產 `assets/js/main.js`（18 projects PASS）。
   - `design-system` 納入 `15_Daily-Drink-Calculator`（`theme-drink`）與 `23_Local-Keep-Notes`（`theme-notes`），同步 `tokens-folder/`，133 Tokens／16 組 WCAG／5 專案對齊全數 PASS。
   - 修補 10 份專案 `AGENTS.md`（`02`/`04`/`07`/`09`/`14`/`17`/`18`/`19`/`22`/`23`）、更新 `IMPROVEMENTS.md`（`09` 至 `v4.9.0`），並更新 10 份過時／舊 `P1–P3` 之 `HANDOFF.md`（`01`/`02`/`07`/`12`/`13`/`16`/`17`/`18`/`19`/`22`）。
   - `21_LPR-Track-Analyzer` 維持原樣未動（工作區原有 `+891 / -228` 行未提交修改，待使用者確認收斂方式）。

## 尚未完成 (Remaining Work)
- **🔴 阻斷（必須修）**：無（`21_LPR-Track-Analyzer` 多車 UX 優化已完成 `.legend-tip` 修補、語法／單元回歸 13/13 與 Playwright `file://` 全互動實測，提交推送 `706b274` 並結案）。
- **🟡 重要（當次修正）**：無。
- **🟢 改善建議（暫緩）**：報告§五列舉之舊檔清理（空目錄 `.codex\`、0B `cases.db`、`configs/backups/AGENTS.workspace-root-20260812.md` 等）可於後續順手處理。

## 驗證結果 (Validation)
- 2026-12-28～29：憲法 v8.13 與 Skill 同步驗證（`sync_codex.ps1 -Execute` ＋ `-CheckOnly` 全數 `Current`）、全 20 倉 `workspace_sync_hub.ps1 -Action Scan` 遠端對齊、`dev-hub.ps1 -PreviewOnly` 與 `git diff --check` 通過。
- 2026-12-22 `dev-hub.ps1` 升級驗證：單一 UTF-8 BOM PASS、`powershell.exe` 5.1 `-PreviewOnly` PASS（7.3s）、`pwsh.exe` 7 `-PreviewOnly` PASS（8.9s）、`'Q'` 互動退出 PASS、`test_v16_acceptance.ps1`（11/11 PASS）、`test_agy_portable_sync.ps1`（7/7 PASS）、`git diff --check` PASS。
- 2026-12-21 全生態系部署與交付：`sync_codex.ps1 -Execute`、`verify-agent-environment.ps1`（ALL PASS），以及 16 倉全數提交推送 CLEAN。

## Git 狀態與下一步建議
- Working Tree：本筆提交並推送至 `origin/main` 後為 CLEAN。
- 下一步：可隨時展開新任務或於後續順手清理報告§五之低優先舊檔。
