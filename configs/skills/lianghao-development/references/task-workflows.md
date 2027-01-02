# 日常任務流程、治理邊界與交付前檢查 (Task Workflows & Readiness)

## 1. 專案文件權威劃分與協作邊界

- **規則衝突優先序**（決定該怎麼做）：1. 使用者當次明確要求（不違反安全底線）➜ 2. 專案 `AGENTS.md` ➜ 3. 全域 `configs/AGENTS.md` ➜ 4. 最新有效 `HANDOFF.md` ➜ 5. `00_Dev-Control-Center/IMPROVEMENTS.md`。
- **現況事實判定**（決定現在是什麼狀態）：文件與 Git Commit／Diff、Working Tree 或實測結果不符時，一律以後者為準，交接時更正文件。
- **文件職責**：`AGENTS.md` 記專案專屬邊界與驗證指令（禁複製全域憲法）；`HANDOFF.md` 為 Codex 與 Antigravity 共用之單一斷點（禁自建個人交接檔；純討論且未改檔案時免硬建空殼 `HANDOFF.md`）；`README.md`／`ARCHITECTURE.md`／`CHANGELOG.md`／`IMPLEMENTATION_PLAN.md` 按專案需要維護。未經授權不得覆寫對方平台專屬設定目錄。

## 2. 執行原則、三色分級與停止條件

- **四原則**：先讀後改、最小修改、功能相容、真實驗證（禁虛構測試數據）。
- **任務起始確認**：先執行 `git status` 確認分支與工作區，讀專案 `AGENTS.md` 與 `HANDOFF.md`，確認任務型態；若涉新架構、Web/PWA、免安裝打包或常見工具雷區，先對照 `lianghao-playbook` 避坑。
- **統一三色分級**：
  - **🔴 阻斷（必須修）**：程式無法執行、核心功能失效、資料毀損遺失、明確安全隱患。
  - **🟡 重要（當次修正）**：高機率誘發異常、重度效能瓶頸、已重現之明確 Bug。
  - **🟢 改善建議（不阻礙交付）**：架構再抽象化、語法或框架升級、微小視覺偏好、假設性極限邊界。
- **停止條件**：目標達成、核心功能正常、必要測試與實測通過且無阻斷性問題時，即判定「目前版本可交付」並立即停止擴大修改。

## 3. 四類日常任務流程

### A. 唯讀健康檢查（`AUDIT`）
> **鐵律**：100% 唯讀，絕不修改任何程式碼、文件或設定檔。
1. 記錄分支、Commit SHA、上游狀態與未提交異動。
2. 核對 `AGENTS.md`、`README.md`、`CHANGELOG.md`、`HANDOFF.md` 與實碼是否一致，找出技術債或殘留檔。
3. 執行唯讀測試與語法檢查，掃描硬編碼路徑、金鑰與敏感資料。
4. 產出報告：列已確認事實與風險，依 `🔴 / 🟡 / 🟢` 分級建議。

### B. 問題修復（`FIX`）與優化（`IMPROVE`）
- 需求明確時直接執行，不重新啟動探索問卷。
- **`FIX`（先取證、禁盲猜）**：重現問題 ➜ 取得真實執行證據（錯誤堆疊、狀態快照或診斷紀錄）定位根因 ➜ 最小必要修改 ➜ 跑專屬測試與回歸測試。同一問題修改 1 次仍未排除時，**強制轉入取證模式**：先列假設、補 `[DBG-TMP]` 精準觀測點（關鍵輸入、分支、狀態前後值）或開啟診斷模式，拿到真實輸出確認根因再修，嚴禁憑截圖連續猜改。
- **`IMPROVE`**：先量測修改前基準數據（秒數、記憶體、步驟數）➜ 最小異動實作並維持外部介面相容 ➜ 重測對比前後數據。
- **強制執行後檢查（凡改動畫面或執行期邏輯必執行）**：
  - **純 Web / PWA / HTML 工具**：實際開啟受影響入口（內建瀏覽器、既有 Playwright 或測試），走過受影響互動流程，確認 `console.error`、`pageerror` 與非預期失敗請求（404／500）為 0。
  - **Python / C# WPF / 桌面與 CLI 工具**：以合成假資料實跑啟動與受影響功能（或最小冒煙命令），確認正常啟動與結束（exit code 0、無未捕捉例外）且當次日誌無新增 `ERROR`／`Traceback`／`Exception`。
  - **環境受限處理**：若因無 GUI 權限、實機硬體或隔離內網而無法自動跑畫面，誠實標示未實測範圍，改跑邏輯冒煙並提供單行驗證／取證指令給使用者。
- **變更後自檢**：語法／編譯無錯、針對性測試與執行後檢查通過、`git diff` 無誤改無關模組、無空吞例外（`catch {}`／`except: pass`）、無殘留暫存檔與 `[DBG-TMP]` 臨時除錯輸出（保留正式診斷日誌機制）、註解與文案為 100% 台灣繁體中文。

### C. 跨 Agent 交接（`HANDOFF`）
1. 鎖定五項元資料（Repository Full Name、Branch、Commit SHA、Skill Version、Task Type），本機路徑僅供參考。
2. 依 [交接範本](../templates/handoff.md) 更新單一 `HANDOFF.md`，誠實記錄已完成、刻意未修改、驗證證據、未驗證項目與 `🔴 / 🟡 / 🟢` 待辦。
3. **對話過長切換指引**：
   - **Codex 環境**（無自動 Hook）：自行以約 **15 輪（黃燈）／25 輪（紅燈）** 作為換新對話參考，更新 `HANDOFF.md` 並以白話提醒使用者。
   - **Antigravity 環境**：本階段告一段落或使用者主動喊「換新對話」，且具備 `ANTIGRAVITY_LS_ADDRESS`、`ANTIGRAVITY_CSRF_TOKEN`、`ANTIGRAVITY_CONVERSATION_ID` 時，先擬 `[專案名] <版本或主題>｜<重點>` 新舊標題並以 `ask_question` 顯示 4 選 1 白話卡片（① 交接改名再開空白新對話〔推薦〕② 同上並讓新對話先讀交接檔 ③ 只改名不開新 ④ 留原對話）。點選後務必經內建終端機（`run_command`，勿用 MCP 殼層）執行 `00_Dev-Control-Center/configs/hooks/session-handoff.mjs`（無該目錄時讀 `%USERPROFILE%\.gemini\config\hooks.json` 取同目錄腳本）：① `--old-title --new-title`、② 加 `--prompt`（多行改用 `--prompt-file`）、③ `--old-title --rename-only`、④ 不執行；預設補 `handed-off` 不封存並附 `[前往新對話](conversation://<id>)`。

## 4. 交付前檢查（提交、推送或建立 PR）

> `commit`、`push`、建立 PR 或任何遠端寫入，皆須先取得使用者當次明確同意。

1. **Git 狀態**：執行 `git status --short --branch` 確認分支與遠端；有未提交變更時不得直接 `git pull`。
2. **最小相關測試**：依專案既有設定跑相關測試；不為測試改寫產品設定或臨時加裝套件，亦嚴禁刪減斷言、`skip` 或放寬門檻來湊綠燈。
3. **Web 實測（如適用）**：依 `webapp-testing` 優先用 Agent 內建瀏覽器或專案既有 Node.js Playwright，確認核心互動、零未捕捉例外與必要截圖。
4. **差異與格式**：提交前跑 `git diff --cached --check` 與 `git diff --cached`，並用 `git diff --check`、`git status --short` 核對未暫存檔；推送或建 PR 前對目標分支跑 `git diff --check origin/main...HEAD`。
5. **敏感資料掃描**：僅掃描即將交付的異動，確認無 API 金鑰、權杖、私鑰、密碼連線字串、硬編碼本機路徑（如 `C:\Users\...` 或固定磁碟代號）、本機設定檔（如 `%USERPROFILE%\.lianghao\config.json`）或大型測試暫存檔。偵測到疑似值時絕不重印完整內容，僅回報檔案與行號並中止建議提交。
6. **判定與回報**：逐項標示「通過／略過（原因）／失敗」與實際指令；僅當全部適用項目通過時才標示「可提交」，並提供建議的 Conventional Commit 訊息。

## 5. 任務指派簡式（多 Agent 委派選用）

跨工作階段或委派子 Agent 時，提供：`專案全名`、`當前分支`、`Commit SHA`、`任務型態`、`任務目標與驗收條件`、`限制與不做範圍`、`預期產出`。
