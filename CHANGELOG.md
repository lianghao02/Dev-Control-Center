# 📜 變更歷史 (CHANGELOG)

## 🚀 v1.9.0 (2026-12-02)

- **Antigravity (AGY) 跨機搬家與環境同步（A + B 架構）**：
  - 新增公開標準清單與脫敏範本：[configs/agy-plugins.json](configs/agy-plugins.json)（10 套 Marketplace、2 套 Git 開源、1 套搬家包本地外掛與內建 `swarm` 旗標）與 [configs/agy-config.template.json](configs/agy-config.template.json)。
  - 新增 [scripts/lib/agy-environment.ps1](scripts/lib/agy-environment.ps1) 與 [scripts/sync_agy_environment.ps1](scripts/sync_agy_environment.ps1)，支援 `-CheckOnly` 唯讀比對、`-Execute` 安裝外掛與安全合併設定（保留既有憑證與去重權限白名單）。
  - 新增 [scripts/export_agy_bundle.ps1](scripts/export_agy_bundle.ps1)（含 `新電腦一鍵安裝.ps1`／`0_新電腦一鍵安裝.bat` 與選配 `-IncludeConversations` 對話冷備份保護），並於 [scripts/dev-hub.ps1](scripts/dev-hub.ps1) 新增 `[5] AgyCheck / AgySync / AgyExport` 入口。

## 🚀 v1.8.0 (2026-11-22)

- **收斂中樞定位**：聚焦為「AI 規範總部 + 工具清冊」，移除跨專案總打包腳本（`build_all_desktop_apps.ps1`）與一次性整理／修復驗證腳本，並移除已廢止之 `15_chainflow-inspector` 引用（管理目標收斂為 16 個 Repository）。
- **全域憲法 v8.7 與 16 套 Skill 契約對齊**：補齊規則衝突層級中全域憲法定位、最小讀取免重讀已注入憲法、第三方外掛安全防線與 `test`/`ci` Commit 類型；統一全數 16 套 Skill 的單行 `description` 格式與桌機遊戲邊界，並強化 `check_skill_contracts.py` 唯讀結構檢查。
- **中樞圖解文件**：`README.md` 補入中樞安全同步與全域憲法／Skills 三平台部署 Mermaid 流程圖，並補齊 `check_skill_contracts.py` 說明。

## 2026-10-21

- **收斂入口**：只保留 `0_開發中樞.bat`／`scripts/dev-hub.ps1` 終端選單；移除 GUI 儀表板（`0_控制中心_手帳儀表板.bat`、`scripts/gui.ps1`、`scripts/gui/MainWindow.xaml`）。
- **收斂同步腳本**：只保留 `scripts/workspace_sync_hub.ps1`；移除功能重複的 `scripts/sync_projects.ps1`，以及未被任何入口引用、且帶有自動提交參數的 `scripts/push_projects.ps1`。
- 更新 README 入口對照表與新電腦流程、AGENTS.md 邊界，以及 `scripts/tests/test_v16_acceptance.ps1` 的入口測試。
- **選單白話化**：`scripts/dev-hub.ps1` 每個選項改用白話描述並加註會不會動到檔案。
- **加入 Claude Code**：`scripts/sync_codex.ps1` 將 15 個共用 Skills 部署至 `~/.claude/skills/`，並產生 `~/.claude/CLAUDE.md` 以 `@` 匯入 `configs/AGENTS.md`；全域憲法適用對象與交接規範補入 Claude Code；`verify-agent-environment.ps1` 與 `test_skill_environment.ps1` 一併驗證 Claude 目錄。
- **三平台用語與觸發描述**：憲法 4.2 改為「多 Agent」、第 3 節探索與 UI 兩段縮為摘要並指向 Skill；`webapp-testing`、`project-readiness-check`、`document-to-markdown`、`project-governance.md`、`skill-creator` 改為三平台中性寫法；`lianghao-development`、`safe-data-processing`、`taiwan-office-automation`、`windows-tool-ux` 描述補上中文觸發情境。
- **文件職責與事實判斷**：憲法 4.1 補入 `MEMORY.md` 定位（歷史參考），衝突順序拆為「規則優先順序」與「現況以 Git／實測為準」，4.3 讀取順序與工作區 `AGENTS.md` 對齊；工作區 `MEMORY.md` 移除已廢止的 `00_home` 與自動 Commit 流程（舊版封存於 `.memory/`）。

## 2026-10-12

- 完成 20 個工作區專案同步盤點；4 個產品專案成果已推送，14 個產品專案原已同步。
- 整理行事曆、訂閱小帳、手作配方、桌面工具與公文專案更新紀錄；公文專案遠端不存在，待確認重建。
- 保存驗證、遠端 SHA 與部署邊界於 docs/github-sync/2026-10-12.md；不建立新 Release。


## 🚀 v1.7.0 (2026-09-10)
- **雙入口架構**：新增 `0_開發中樞.bat` 與 `scripts/dev-hub.ps1`；日常操作改由 BAT／CLI 選單進入，原 1～3 批次快捷入口完整保留。
- **GUI 選用化**：GUI 啟動後不再自動執行 Level 1；改由使用者手動選擇 Level 1／2／3 掃描，避免每次開啟都建立背景掃描生命週期。
- **Git 掃描中介精簡**：本機狀態掃描直接呼叫 `git.exe`，不再額外啟動 `cmd.exe`；仍採單次 porcelain v2 查詢與既有安全狀態分類。

## 2026-09-09
- **啟動與掃描修正**：Level 1 改於首次畫面 Render 後以背景 Job 執行，完成後由 UI Dispatcher 更新；Tab Header 明確繼承前景色，啟動 BAT 先執行檢查後分離 GUI 程序。
- **掃描效能**：Git 狀態由每個 Repository 四次子程序呼叫收斂為一次 porcelain v2 查詢；14 專案實測由 160.953 秒降至 40.301 秒。

## 🚀 v1.6.0 (2026-09-08)
- **日常操作中心化與啟動最佳化 (秒開)**：移除 GUI 載入時阻塞性的非必要 CLI 工具鏈檢查，改為啟動後立即呈現手帳 Shell 並背景非同步執行快速掃描，達成 UI 真正秒開。
- **三級專案狀態掃描機制**：
  - **Level 1（快速掃描）**：純本機掃描 Working Tree 與已取得之 HEAD/Upstream 狀態，不連網、秒級完成。
  - **Level 2（遠端重整）**：執行 safe fetch origin，取得真實雲端領先／落後狀態。
  - **Level 3（完整檢查）**：一鍵檢測 Git 狀態 + 語言工具鏈 + Agent 規則對齊度 + 桌面建置狀態 + 桌面捷徑完整性。
- **日系手帳雜貨風 GUI (LiangHao 開發手帳)**：新增 `0_控制中心_手帳儀表板.bat`、`scripts/gui.ps1` 與 `scripts/gui/MainWindow.xaml`。提供 70% 專業管理工具清晰度 + 30% 日系手帳美學（米白底色、芥末綠、乾燥玫瑰色彩標籤、紙質便籤卡片）。
- **專案版本解析與桌面建置強化**：
  - 專案清單與同步中樞全面支援 `Get-RepositoryVersion` 動態解析版號。
  - 桌面應用程式 Tab 支援指定單一專案建置與預覽，新增桌面捷徑狀態檢測（`Test-DesktopShortcutsStatus`）。
- **完整 14 專案管理**：`development-repositories.json` 納入第 14 個專案 `14_Google-Photos-Takeout-Organizer`，提供即時狀態掃描與過濾。
- **10 條嚴格安全防線**：全面落實 Git 安全狀態流（只 Push 已存在 Commit、只 `--ff-only` 快轉更新、`Modified`/`Diverged`/`Conflict` 嚴格略過；執行前再次檢查狀態；網路失敗安全標註為「無法確認」而非誤判「已同步」）。
- **建置與發布嚴格分離**：GUI 桌面建置分頁直連現有穩定之 `build_all_desktop_apps.ps1`，不混淆日常建置與正式 Tag 發布流程。
- **環境初始化隔離**：將 Git、PowerShell、Python、.NET 之檢測與「全新電腦初始化（Clone 專案 / 建立 Python 可攜環境）」分區管理，避免日常使用誤觸初始化動作。
- **Codex / Antigravity 治理強化**：支援 `AGENTS.md` 與中央 Skills 設定檢查與分流同步（封裝 `sync_codex.ps1`），維持控制中心職責，不偏題建立聊天介面。
- **自動化驗收測試套件**：建立 `scripts/tests/test_v16_acceptance.ps1`，涵蓋 Clean、Modified、Ahead、Behind、Unknown、Missing、隔離性、14 專案掃描、Build 預覽、版本解析與 GUI 載入 11 大核心測試，驗收全數 100% 通過。

## 2026-09-03
- **中央同步可靠性**：同步中樞以分支實際上游判定 `Synced`、`Modified`、`Ahead`、`Behind`、`Diverged`、`Error` 與 `Missing`；拉取僅允許快轉，推送只處理既有提交。
- **新電腦可攜性**：核心腳本改由 `00_Dev-Control-Center` 所在位置推導開發根目錄，移除對固定 `D:`／`C:` 路徑的假設；MCP 設定部署時自動填入實際專案位置。
- **個人設定保護**：`sync_codex.ps1 -Execute` 不再隱含強制覆蓋；只有明確加上 `-Force` 才能覆蓋受管理目標的既有修改。
- **相容性與驗證**：統一 PowerShell 主控台 UTF-8 初始化，並新增本機 Git 狀態分類測試。

## 2026-08-26
- **PowerShell 入口相容性**：三個旗艦 BAT 與環境、同步子腳本優先使用 PowerShell 7；未安裝時自動退回 Windows PowerShell 5.1。同步前備份另以目標路徑分隔，避免同秒同名設定檔互相覆蓋。
- **中樞同步防護**：智慧同步改為支援 `main`／`master`，只拉取乾淨版本庫、只推送既有提交，保留未提交修改供逐案檢視。
- **集中建置校準**：`03`、`04`、`06`、`09` 的發布版號改由各自 `version.txt` 讀取，並修復 Windows PowerShell 5.1 的 UTF-8 BOM 解析相容性。
- **環境入口對齊**：Python 可攜環境明確標示為 `python_embed`，並按核心、建議與選配元件說明開發工具鏈。
- **批次檔編碼標準化**：根目錄 7 個 `.bat` 批次檔全數改採 UTF-8 with BOM 與標準 Windows CRLF 行尾，徹底排除 CMD.exe 雙擊啟動時解析中文造成的語法錯誤、標籤跳轉失敗與閃退。
- **控制台編碼強化**：所有核心 PowerShell 腳本強制設定 `[Console]::OutputEncoding = UTF8`，杜絕 PowerShell 5.1 在繁體中文環境預設 CP950 引起的終端問號與方塊亂碼。
- **AI 設定同步容錯自癒**：修復 `sync_codex.ps1` 遇 0 位元組空檔案（如未配置的 `mcp_config.json`）直接崩潰的臭蟲，並優化預覽模式為非中斷警告。
- **00_home 免 Git 自癒升級**：`sync_projects.ps1` 新增非 Git 目錄自癒機制，若新電腦以 ZIP 下載解壓，執行更新時會自動初始化為標準 Git 版本庫並連結遠端。
- **Python 專案清單校準**：將已全面升級為 C# .NET 8 原生架構的 `09_PaperSwitch` 自主力 Python 可攜清單移除，確保三大 Python 專案（`01`, `07`, `10`）建置與健康診斷 100% 綠燈。
- **首頁門戶三分區重構**：`index.html` 全面升級為「🌐 現代純前端．免安裝即開即用」、「⚡ Windows 原生．極致秒開桌面工具」與「🧠 AI 深度學習．科技偵查與行政自動化」三大清晰領域陣營，完美對齊全域開發憲法 v8.1。
- **專案歸屬與標籤校準**：修正 `03_Police-Image-Toolkit` 錯置於網頁區問題；校正 `09_PaperSwitch` 為 C# .NET 8 原生架構（v4.0.0）並移除 Python 標籤；更新 `06`（v6.2.0）、`03`（v11.2.0）最新版本號與 Tauri 桌面雙重屬性。

## 2026-08-24
- **技術盤點文件**：README 明列工作區的實際技術分流，以及 `03`、`06` 已完成 C#／.NET 8／WPF 遷移的狀態。
- **說明校正**：將 `06` 自主力 Python 可攜專案清單移除，保留其歷史 Python 備援版本的定位。
- **環境管理校準**：第 5 支工具改以核心／建議／選配分級檢測語言環境；Node.js 不再列為全域必要項目，Rust、WebView2 Runtime 與 C++ Build Tools 僅於 Tauri 工作需要時提示。

## 🚀 v1.4.0 (2026-08-19)
- **分類儀表板**：首頁門戶重構為雙分區固定結構（「🌐 免安裝．瀏覽器即開即用」與「💻 本機應用．高效桌面與 AI 工具」）。
- **視覺標籤升級**：卡片增加「免安裝」綠色膠囊標籤與「Python / AI Skill」環境屬性標籤，大幅提升使用者的執行決策速度。
- **排版固定與穩定性**：優化 CSS Grid 與等高拉伸版面，徹底解決不同螢幕與文字行數伸縮造成的版面錯位問題。

## 🚀 v1.3.0 (2026-08-17)
- **發布指南**：補齊下載、必要軟體、執行入口、離線環境與備份方式。
- **路徑修正**：快速開始範例改為實際的 `scripts\sync_projects.ps1` 路徑。
- **版本盤點**：同步 12 個 Repository 的發布版本與首頁卡片資料。

## 🚀 v1.2.3 (2026-08-17)
- **環境自癒系統**：新增 `setup_all_envs.ps1` 與 `4_建置所有Python專案環境.bat`，支援一鍵為 5 個 Python 專案佈置免安裝可攜版 Python 3.13。
- **單一專案獨立發布**：各 Python 專案（`01`, `06`, `07`, `09`, `10`）全面配備 `RUN.bat` 與 `setup_and_run.ps1`，支援隨身碟即插即用、本機 ZIP 優先解壓與線上自動自癒下載。
- **相容性修復**：解決可攜版 Python `._pth` 載入編碼問題，採用嚴格 ASCII 無 BOM 格式，杜絕 `ModuleNotFoundError: No module named 'encodings'` 崩潰。

## 🚀 v1.2.2 (2026-08-16)
- **智慧偵測**：`scripts/sync_projects.ps1` 升級自動磁碟判斷機制（優先判定 `D:\Development\GitHub`，無 D 槽電腦自動自適應至 `C:\Development\GitHub`）。
- **防禦安全**：新增危險路徑黑名單防禦（`Test-IsDangerousPath`），阻擋誤在桌面（Desktop）、下載（Downloads）、使用者目錄或系統根目錄執行，杜絕檔案污染。
- **批次推播與捷徑**：新增 `scripts/push_projects.ps1` 批次推播腳本與 4 個一鍵雙擊 `.bat` 啟動捷徑；批次檔統一使用 UTF-8（無 BOM），啟動時切換至 UTF-8 字碼頁以顯示繁體中文。
- **體驗中文化**：全面升級推播與同步腳本之控制台輸出為 100% 繁體中文，並隔離 Git 底層 stderr 避免 PowerShell 5.1 `NativeCommandError` 誤判中斷。
- **門戶頁面校準**：`index.html` 修正卡片標籤嵌套問題，依專案編號排序 12 個作品卡片並同步最新版本號。

## 🚀 v1.2.1 (2026-08-13)
- **修復**：修正 `CHANGELOG.md` UTF-8 無 BOM 檔案編碼，排除歷史文字亂碼問題。
- **文件**：更新 README，補充同步腳本的安全邊界、版本資訊與編碼原則。
- **安全性**：升級 `sync_codex.ps1` 與 `sync_projects.ps1` 的寫入機制，採用 .NET API (`WriteAllText`) 避免 PowerShell 5.1 產生 UTF-8 BOM 導致雜湊比對失敗。
- **防禦**：補強 `sync_projects.ps1` 之 Git 指令 Exit Code 攔截與路徑引號防護。
- **防禦**：升級 `update_home_html.py`，新增符號連結 (Symlink) 檢驗與路徑安全邊界防禦。

## 🚀 v1.2.0 (2026-08-10)
- **核心架構更新**：全域憲法 v7.1 及 Configs 備份與 D 槽架構對齊。
- **路徑與快取優化**：清除 C 槽與 D 槽開發環境雜亂，設置 `D:\Caches` 統一快取目錄（`HF_HOME` / `PIP_CACHE_DIR` / `PLAYWRIGHT_BROWSERS_PATH`）。
- **專案結構與文件**：專案資料夾前綴數字命名法，更新全域憲法 v7.1 與 `CODEX.md`。
