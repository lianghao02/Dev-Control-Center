# LiangHao Dev Control Center (開發控制中心)

本 Repository 為 LiangHao 開發環境與多專案治理的中央控制中心。保存全域開發憲法 v8.7、16 個預設 Agent 技能庫（15 個共用 + 1 個 Antigravity 專用，內含 LiangHao 四大核心領域技能庫）、18 個開發 Repository 清單（含本中樞與其他 17 個專案），以及 Windows 環境檢查、設定同步與 Antigravity 跨機搬家腳本。目前版本為 **v1.9.0**。

> 🌐 **公開專案展示入口**：所有作品集、Demo 與 GitHub Pages 頁面已獨立遷移至 [lianghao02/Project-Hub](https://github.com/lianghao02/Project-Hub)（展示站：[https://lianghao02.github.io/Project-Hub/](https://lianghao02.github.io/Project-Hub/)）。中央控制中心專注於環境與治理，不再兼任展示網站。

## 專案概念與開發原因

開發中樞將多個 Repository 的環境檢查、啟動入口、Git 狀態與 Agent 規範集中管理。開發背景是跨專案切換時，工具版本、操作步驟與交接文件容易分散，造成重複設定或誤操作。

它面向本機維護者，重點是先檢查、顯示差異，再依明確模式執行。全域憲法與共用 Skills 以 `configs/` 為唯一維護來源；對外成果展示交由 Project Hub，不在此混入展示網站功能。管理範圍為 17 個其他專案，連同本中樞共 18 個 Repository。

**典型流程**：查看各專案狀態 → 唯讀環境／設定檢查 → 處理確認過的差異 → 個別專案驗證。

## 技術架構現況（2026-10-16）

- 工作區主力技術依專案用途分流：AI 鑑識與行政自動化維持 Python、免安裝資料與互動工具維持純 Web / Node.js、Windows 原生工具採 C#／.NET 8／WPF。
- `03_Police-Image-Toolkit`、`09_PaperSwitch` 與 `19_DesktopFramesPlus` 採 C#／.NET 8／WPF；原舊版目錄已於 2026-10-21 移除，需要時可由各專案的 Git 歷史取回。
- `04_Photo-Report-Generator` 採純前端 Web SPA 與 Tauri 2 桌面封裝，不依賴 VBA 或 Microsoft Office；其他專案的技術與遷移邊界以各自 README 為準。
- 專案入口網站已獨立為 `13_Project-Hub`，採純靜態 Web 與 GitHub Pages 託管。
- 涵蓋 `14_Google-Photos-Takeout-Organizer`、`16_Wuxia-Typing-Legend`、`17_Subscription-Manager`、`18_AromaCraft-Studio`、`19_DesktopFramesPlus`、`20_LocalAgentDesk` 與 `22_kid-stock-monopoly`，總計管理 18 個 Repository（含本中樞）。

## 下載、需求與執行入口

- **用途**：集中管理專案清單、Git 同步、Codex／Antigravity／Claude Code 規則，以及仍採 Python 的專案可攜環境。
- **必要軟體**：Windows 10/11、Git for Windows；建議使用 PowerShell 7，未安裝時各入口會自動退回 Windows PowerShell 5.1。管理功能本身不要求先安裝 Python。
- **下載**：`git clone https://github.com/lianghao02/Dev-Control-Center.git 00_Dev-Control-Center`。
- **唯一入口**：雙擊 `0_開發中樞.bat` 進入終端選單，所有功能都從這裡進入；也可用 `scripts\dev-hub.ps1 -Action <名稱>` 直接執行單一功能。
- **網路需求**：Clone、Pull、Push 與首次下載 Python 可攜核心時需要網路；若本機 `downloads/` 已有安裝母檔（僅供本機離線快取，不納入版本控制），Python 環境可離線建置。
- **打包方式**：本專案是管理腳本集合，不需編譯或安裝；備份時保留完整資料夾即可。

## 入口與功能對照

根目錄只保留一個入口 `0_開發中樞.bat`；BAT 只負責定位 PowerShell 並啟動 `scripts\dev-hub.ps1`，Git、建置、環境與 Agent 邏輯皆集中於 PowerShell。

| 選單 | `-Action` | 做什麼 | 實際呼叫 |
|---|---|---|---|
| [1] | `QuickScan` | 唯讀快速檢查所有專案的本機 Git 狀態 | `scripts\workspace_sync_hub.ps1 -Action QuickScan` |
| [2] | `SafeSync` | 補 Clone 缺少的專案 → 安全快轉 → 推送既有提交 | `scripts\workspace_sync_hub.ps1 -Action Auto` |
| [3] | `AgentCheck`／`AgentSync` | 檢查或同步全域憲法與共用 Skills | `scripts\sync_codex.ps1 -CheckOnly`／`-Execute` |
| [4] | `Environment` | 開發工具鏈與 Python 環境檢查 | `scripts\setup_environment_hub.ps1` |
| [5] | `AgyCheck`／`AgySync`／`AgyExport` | 比對或套用 AGY 外掛與脫敏設定、匯出新電腦搬家包（`.zip`） | `scripts\sync_agy_environment.ps1`／`scripts\export_agy_bundle.ps1` |

多專案 Git 同步只由 `scripts\workspace_sync_hub.ps1` 負責（桌面應用建置與打包改由各專案自行維護，中樞專注於 AI 規範同步與專案清冊治理）。

```mermaid
flowchart TD
    A["雙擊 0_開發中樞.bat\n(薄啟動器 → scripts/dev-hub.ps1)"] --> B{"選擇執行項目"}

    B -->|"[1] QuickScan / [2] SafeSync"| C["workspace_sync_hub.ps1\n讀取 development-repositories.json (18 個專案)"]
    B -->|"[3] AgentCheck / AgentSync"| D["sync_codex.ps1\n檢查或部署憲法與 Skills"]
    B -->|"[4] Environment"| E["setup_environment_hub.ps1\n檢查本機工具鏈與 Python 環境"]
    B -->|"發版前版本核對"| F["check_release_versions.py\n跨專案版本比對 (公開展示交由 13_Project-Hub)"]

    C --> G{"各專案 Git 狀態判別"}
    G -->|"Missing"| H["補 Clone 至上一層工作區"]
    G -->|"Modified (有未提交修改)"| I["直接略過並保留現場\n嚴禁 checkout / stash / 覆寫"]
    G -->|"Behind"| J["僅執行 pull --ff-only\n不自動 merge 或 rebase"]
    G -->|"Ahead"| K["僅推送既有提交\n不自動執行 git add / commit"]
    G -->|"Synced / Diverged / Error"| L["記錄狀態並於結尾清單回報"]
```

補充說明：

   - 選單項目 **`[3] 檢查 / 同步 Agent 設定`** 支援一鍵執行：
      - `1`：**AgentCheck（唯讀檢查）**，比對本機與三平台（Codex / Antigravity / Claude）的技能目錄與雜湊一致性。
      - `2`：**AgentSync（正式同步）**，一鍵將全域憲法與 16 個預設 Skills（15 個共用 + 1 個 Antigravity 專用）鏡像推播至各平台原生設定目錄。
   - 優先使用 PowerShell 7，未安裝時自動退回 Windows PowerShell 5.1；以 BAT 自身位置推導路徑，不依賴固定磁碟代號或目前工作目錄。
   - PowerShell 7 的唯讀快速掃描採最多 4 條平行工作；Windows PowerShell 5.1 維持序列掃描，兩者均使用相同安全狀態分類。

> 2026-11-22 收斂定位：將本專案專注收斂為「AI 規矩總部 + 工具清冊」，移除過時的跨專案總打包腳本（`build_all_desktop_apps.ps1`）與一次性目錄整理／修補驗證腳本；各桌面專案改由各自腳本維護建置。
> 2026-10-21 收斂入口：移除 GUI 儀表板與重複的同步腳本。
> - **全專案智慧同步**：掃描全部專案的本機與雲端狀態，只拉取乾淨的版本庫、只推送既有提交，未提交的修改一律保留並提示；支援 `main` 與 `master`。
> - **環境建置與工具安裝**：Python 專案環境（`01`、`07` embedded；`12` 使用 3.13 `.venv`；`14` 僅檢查既有 `.venv`），以及 Git、GitHub CLI、Python 3.13、.NET 8 等核心工具。

## 發布前版本檢查

```powershell
python scripts/check_release_versions.py            # 檢查全部專案（唯讀）
python scripts/check_release_versions.py 09 19      # 只檢查指定編號
python scripts/check_release_versions.py --online   # 另外比對最新 git tag 與 GitHub Release
```

比對各專案的程式內版本（`version.txt`、`package.json`、`tauri.conf.json`、`.csproj`、`pyproject.toml`）、README 標題與 CHANGELOG 最新已發布標題。程式內版本互相矛盾時結束碼為 1；tag 或 Release 落後只會提醒。發布前請先確認無矛盾，發布後再用 `--online` 核對，並同步 `13_Project-Hub` 的展示版本。

## 新電腦快速開始

先安裝 Git for Windows，再於 PowerShell 執行：

```powershell
New-Item -ItemType Directory -Path 'C:\Development\GitHub' -Force
git clone https://github.com/lianghao02/Dev-Control-Center.git 'C:\Development\GitHub\00_Dev-Control-Center'
$hub = 'C:\Development\GitHub\00_Dev-Control-Center\scripts\dev-hub.ps1'

# 唯讀檢查：列出已存在與缺少的專案
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hub -Action QuickScan

# 補 Clone 缺少的專案並安全同步
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hub -Action SafeSync

# 部署 Codex、Antigravity、Claude Code 規則（先檢查差異，再正式同步）
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hub -Action AgentCheck
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hub -Action AgentSync

# 同步 Antigravity 外掛與可攜設定範本（若要帶本地外掛與自訂偏好，建議改用原電腦匯出的 agy-portable-bundle-*.zip）
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hub -Action AgyCheck
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $hub -Action AgySync
```

### 原電腦匯出搬家包（A + B 混搭流程）

在原電腦執行 `[5] → 3`（或 `scripts\export_agy_bundle.ps1`），會於本機 `exports/`（已列入 `.gitignore`）產出不含 OAuth 憑證與個人絕對路徑的 `agy-portable-bundle-*.zip`（內含脫敏 `config.json`、無公開來源外掛如 `agy-cockpit`、開源外掛副本與 `0_新電腦一鍵安裝.bat`）。拿到新電腦解壓後雙擊 `0_新電腦一鍵安裝.bat` 即可一次完成中樞 Clone、`SafeSync`、`AgentSync` 與 AGY 外掛／設定還原，最後僅需在 Plugins Manager 手動登入需 OAuth 授權的外掛。若需額外冷備份本機對話紀錄，可另加 `-IncludeConversations` 產出獨立的 `agy-conversations-*.zip`（需先關閉 Antigravity）。

同步會依 [development-repositories.json](development-repositories.json) 處理 18 個 Repository（含本中樞與其他 17 個專案），缺少的專案會 Clone 到本中樞的上一層資料夾。遇到既有未提交變更時會略過；遇到分支分歧時會繼續檢查其餘專案並於結尾列出，不會自動刪除任何本機資料夾，也不會強制覆蓋 Git 歷史。

## Agent 設定與治理機制

- **全域規則唯一編輯源**：[configs/AGENTS.md](configs/AGENTS.md)（部署至各 Agent 環境之全域開發憲法 v8.7）
- **共用技能庫唯一編輯源**：`configs/skills/`（Canonical 來源目錄，共 16 個預設 Skills，嚴禁反向覆蓋）
- **分流部署定義檔**：[configs/skills-manifest.json](configs/skills-manifest.json)（定義 15 個三平台共用與 1 個 Antigravity 專用技能）
- **跨專案改善事項總表**：[IMPROVEMENTS.md](IMPROVEMENTS.md)（所有專案已確認改善與待辦唯一彙整表）
- **當前交接狀態斷點**：[HANDOFF.md](HANDOFF.md)（本專案之工作交接與中斷紀錄）
- **Skill 契約唯讀檢核（v1.8.0 新增）**：`scripts/check_skill_contracts.py`（驗證 16 套 Skill 的 frontmatter、單行 `description` 與參考路徑結構）

### LiangHao 16 個預設技能庫與四大核心基準套件 (Shared Skill Pack v2)

本開發生態系統採用模組化 Skill 架構（預設共 16 個 Skills），其中包含四大核心領域基準套件（均含獨立 `VERSION`、`references/`、`workflows/`、`checklists/`）：

1. **`lianghao-development` (v1.0.0)**：跨 Agent 軟體工程與專案治理標準（AUDIT、EVALUATE、FIX、IMPROVE、RELEASE、HANDOFF 與發布門檻）。
2. **`taiwan-office-automation` (v1.0.0)**：臺灣公務行政與 Office/PDF 自動化（民國日期、Excel 長帳號/前導零防破壞、Word/PDF 雙軌擷取、公文文風）。
3. **`safe-data-processing` (v1.0.0)**：使用者原始資產安全處理（Inspect-First 盤點、Copy 優先、Dry Run 模擬預覽、來源模式驗收、隔離審查概念）。
4. **`windows-tool-ux` (v1.0.0)**：Windows 桌面工具與使用者體驗（Win10/11 雙相容、Portable 免安裝架構、零假死防凍結設計、實測導向非同步）。

### 原生目錄與單向同步機制（Codex／Antigravity／Claude Code）

`scripts/sync_codex.ps1` 執行時，會將中央設定單向部署至三個 Agent 的原生目錄：

- **全域憲法** ➜ `%USERPROFILE%\.codex\AGENTS.md` 與 `%USERPROFILE%\.gemini\config\AGENTS.md`（複製）；`%USERPROFILE%\.claude\CLAUDE.md`（只含一行 `@<configs/AGENTS.md 絕對路徑>` 匯入，Claude Code 每次啟動即時讀取，憲法修訂後不需重新部署）
- **Codex 技能目錄（15 個共用 Skills）** ➜ `%USERPROFILE%\.agents\skills\<skill-name>`
- **Antigravity 技能目錄（15 個共用 + 1 個專用 `skill-creator`，共 16 個 Skills）** ➜ `%USERPROFILE%\.gemini\config\skills\<skill-name>`
- **Claude Code 技能目錄（15 個共用 Skills）** ➜ `%USERPROFILE%\.claude\skills\<skill-name>`；`skill-creator` 不部署，Claude 已有內建同名技能

使用者層的 `~/.claude/CLAUDE.md` 不受「工作區與專案資料夾不得建立 `CLAUDE.md`」限制；該限制只針對 Repository 內的檔案。

其餘 11 個三平台共用技能（`accesslint`、`addyosmani-perf`、`caveman`、`document-to-markdown`、`game-design`、`github-workflow`、`product-design`、`project-planning`、`project-readiness-check`、`release-notes`、`webapp-testing`）與 Antigravity 專用的 `skill-creator` 皆由 `configs/skills-manifest.json` 統一管理分流。`%USERPROFILE%\.codex\skills` 的個人獨立 Skill 與系統原生 Skill 均不會被覆寫。

```mermaid
flowchart LR
    S1["configs/AGENTS.md\n全域開發憲法 v8.7 (唯一編輯源)"] --> CHK
    S2["configs/skills/\n16 個 Skills (唯一編輯源)"] --> CHK
    S3["configs/skills-manifest.json\n分流定義 (15 共用 + 1 專用)"] --> CHK

    CHK["sync_codex.ps1 -CheckOnly\n唯讀比對目錄與雜湊"] -->|"差異確認無誤後執行 -Execute"| DIST["單向備份並推播部署"]

    DIST --> C1["Codex\n.codex/AGENTS.md (複製)\n.agents/skills/ (15 個共用)"]
    DIST --> C2["Antigravity\n.gemini/config/AGENTS.md (複製)\n.gemini/config/skills/ (15 共用 + skill-creator)"]
    DIST --> C3["Claude Code\n.claude/CLAUDE.md (@匯入中央憲法)\n.claude/skills/ (15 個共用)"]
```

### 單獨檢查或同步指令

```powershell
# 唯讀檢查（比對本機與三平台目錄狀態與 Hash）
.\scripts\sync_codex.ps1 -CheckOnly
# 或透過 dev-hub 執行
.\scripts\dev-hub.ps1 -Action AgentCheck

# 正式同步（將全域憲法與所有共用 Skill 推播至三平台）
.\scripts\sync_codex.ps1 -Execute
# 或透過 dev-hub 執行
.\scripts\dev-hub.ps1 -Action AgentSync

# 僅在強制覆蓋目標設定時才使用 Force
.\scripts\sync_codex.ps1 -Execute -Force
```

## 本機專屬資料

以下資料不得提交至 GitHub，必須在每台電腦個別設定：

- `.env`、API Key、Token、密碼
- Python `.venv`
- `node_modules`
- 瀏覽器登入狀態與 Cookie
- 大型模型快取、pip 快取、應用程式快取

各 Python 專案應依自己的 `requirements.txt` 或 `pyproject.toml` 重新建立虛擬環境，不得直接複製其他電腦的 `.venv`。

## 安全設計

- 同步專案前先檢查 Git 狀態；有未提交變更時直接略過。
- 只允許 `pull --ff-only`，不自動合併、rebase 或 force push。
- 同步中樞將每個版本庫明確分為 `Synced`、`Modified`、`Ahead`、`Behind`、`Diverged`、`Error` 或 `Missing`；只有 `Ahead` 會進入「推送既有提交」流程，該流程不會執行 `git add` 或 `git commit`。
- 產生 JSON 與部署文件時使用 UTF-8 無 BOM，避免 PowerShell 5.1 編碼差異。
- 部署前保留可復原備份，並限制備份數量，避免長期累積。

## 路徑架構

- 開發工作區範例路徑：`<磁碟>:\Development\GitHub`（所有腳本皆由自身位置推導，不依賴固定磁碟代號）
- 舊工具相容路徑：`C:\Users\<使用者名稱>\Documents\GitHub`

Junction 屬於選用的本機相容設定，不儲存在 Git 中。詳細規範請參閱 [docs/DEVELOPMENT_ENVIRONMENT.md](docs/DEVELOPMENT_ENVIRONMENT.md)。

環境整理與驗證記錄見 [Python 環境修復](docs/python-environment-repair/RESULTS.md)。`sync_codex.ps1 -CheckOnly -SkipMcpConfig` 可限縮檢查至憲法與 Skills，確認後才使用 `-Execute -SkipMcpConfig`。

## 已知 Bug、限制與疑難排解

以下區分已確認問題、功能限制及待驗證項目；歷史修正不代表舊發行包已自動更新，也不代表本次文件更新重新完成所有功能測試。

| 狀態 | 情境 | 處理方式 |
|---|---|---|
| 操作限制 | 工作目錄有未提交修改，或分支出現分歧。 | 先閱讀差異；安全同步不代表可以自動丟棄修改或代為提交。 |
| 環境限制 | Git、PowerShell 或專案所需 Runtime 缺失。 | 以各工具的檢查模式確認，再處理缺失項目；不要僅為使用中樞而安裝所有選用工具。 |
| 待驗證 | 個別專案已有功能問題，或不同電腦尚未完成啟動驗證。 | 中樞的檢查通過不等於所有應用程式功能通過；查看各專案 README 與 HANDOFF。 |

歷史修正包含 PowerShell 編碼與 Git 狀態辨識等維護問題，詳見 [CHANGELOG.md](CHANGELOG.md)。目前環境與目錄整理證據分別見 [環境修復報告](docs/python-environment-repair/RESULTS.md)、[目錄整理報告](docs/project-layout/RESULTS.md)。

### 問題回報

請提供使用版本／啟動方式、作業系統與相關環境、重現步驟、預期及實際結果，以及去識別的錯誤訊息或最小樣本。先保留現場與來源資料；不要附真實案件、完整帳號、密碼、Token 或 API Key。版本修正以對應原始碼與發行包為準。

## 目前可管理倉庫與歷史清單

`development-repositories.json` 目前記錄 18 個管理目標（含本中樞）。使用者已確認 `06_System-Optimizer-Tool`、`10_Smart-Photo-Organizer`、`15_chainflow-inspector`、`20_Daily-Photo-Report-30Days`（原 `20_Motes-in-Turmoil`）皆已封存或停用並從本機及同步清冊移除，歷史紀錄保留，後續不再同步或重建。
