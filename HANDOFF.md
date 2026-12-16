# HANDOFF

## 核心元資料
- **Repository**：lianghao02/Dev-Control-Center
- **Branch**：main
- **Commit SHA**：繼 `29b49d6` 後之第二波跨專案治理修補提交（已全數提交並推送至各專案 `origin/main`）
- **Skill Version**：v1.0.0
- **Task Type**：IMPROVE / HANDOFF
- **Local Path Hint**：00_Dev-Control-Center

## 目前狀態
可交付（第二波跨專案 `AGENTS.md` 與 `HANDOFF.md` 漂移修補全數完成並通過驗證：20/20 受管專案全數齊備 `AGENTS.md` 與 `HANDOFF.md`，`design-system` 亦已補齊 `AGENTS.md`，且 9 個異動 Git Repository 皆已提交並推送至 `origin/main`）。

## 本輪已完成與異動（第二波：跨專案 `AGENTS.md` 與 `HANDOFF.md` 漂移修補）
1. **補齊 3 份缺漏核心治理文件**：
   - `21_LPR-Track-Analyzer/AGENTS.md`：補齊純靜態離線邊界、傳統 `<script>` 載入順序、預設零外連紙面底圖與防 XSS／個資紅線、六表 Excel 匯出契約與合成資料驗證指令。
   - `design-system/AGENTS.md`：補齊 `mobile-series.tokens.json` 單一真理來源、`tokens-folder/` 自動同步規範、WCAG 2.1 對比門檻、三專案 CSS／Manifest 對齊邊界與 `validate-tokens.mjs` 驗證指令。
   - `15_Daily-Drink-Calculator/HANDOFF.md`：依標準交接範本補齊 `07b7ceb` 現況、14/14 實測基線與單檔離線版同步提醒。
2. **修補 6 個專案過時或矛盾之 `AGENTS.md`（並同步 5 份落後之 `HANDOFF.md`）**：
   - `03_Police-Image-Toolkit`：泛化 `.NET 8 SDK` 版本寫死、補齊 `scripts/test.ps1` 同時執行 `CoreTests` 與 `IndexTests` 說明、補入 v11.7.0 2D 天青視覺風格／`RUN-DEV.bat`／`%LOCALAPPDATA%` 鎖檔與日誌邊界；同步修正 `HANDOFF.md` 殘留 `v11.6.0` 與模糊 SHA（改對齊 `297b668`）。
   - `04_Photo-Report-Generator`：消除「原生 ES 模組」與實際傳統 `<script>` 依序載入的自相矛盾、補齊檔案地圖漏列之 `js/ui/modal-ui.js`／零行內事件 CSP／`?v=` 快取更新機制，以及完整 `npm run test:all` 驗證指令；同步將 `HANDOFF.md` 由「待提交」更新為 `3bbd7d9` 已推送現況與三色分級。
   - `07_auto-learning-bot`：更新 `PySide6` 為 `PySide6-Essentials` 與 `build_portable_release.py` 260 字元／`MSVCP140*.dll` 邊界；修正「API Key 絕不上傳」矛盾改為精準區分服務認證與日誌／介面脫敏、補齊臺北 E 大 `"匿名"` 與 TLS 防線；驗證指令補齊 `scripts/qa.ps1` 與 `powershell`／`pwsh` 雙相容。
   - `08_Financial-Data-Parser`：修正「免建置」說法，明確區分執行期零依賴與開發期同步產物（`npm run build:worker`、`scripts/build-css.ps1`、`js/bank-rules.js` 372 家金融機構碼數規則）；補齊多工作表、跨行歸戶、同名檔與單欄三步驟介面邊界及 `npm test` 驗證指令；同步更新 `HANDOFF.md` 至最新提交 `e85b661`（26/26 測試通過）。
   - `09_PaperSwitch`：解除「嚴禁以點陣圖縮圖二次重壓為 PDF」與 v4.9.0「縮小 PDF 容量」功能之直接矛盾（明定預設維持無損向量合成，僅使用者主動勾選中／高度掃描件壓縮時始由 `PdfCompressionService` 重繪並具不越壓越大保護）；補上 PowerPoint 唯讀防誤關保護、精簡重複全域憲法條款並補齊 `powershell`／單檔建置與啟動器測試指令；同步更新 `HANDOFF.md` 至 `v4.9.0`（`603e2ea`、147/147 測試）。
   - `11_Calendar-Card-App`：修正過時「莫蘭迪」視覺為 `design-system/mobile-series` 暖紙手帳觸感系（寶藍 `#2563EB`／暖紙底 `#FAF5E8`）、修正「未完成前不得切換」與「未來導入 PWA」為現行 Firebase 正式上線與標準 PWA／SW 隔離邊界，並補齊 `npm test`、`npm run test:rules` 與 `validate-tokens.mjs` 驗證指令；同步校準 `HANDOFF.md` 至 `1dafee1`（29/29 測試通過）。

## 尚未完成（留待後續選做）
- **🔴 阻斷（必須修）**：無。
- **🟡 重要（當次修正）**：無（第一波與第二波核心治理項目皆已完成並推送）。
- **🟢 改善建議（可做可不做）**：
  - 清理受版控歷史備份 `configs/backups/AGENTS.workspace-root-20260812.md`、工作區空目錄 `.codex\` 與 `sync_codex.ps1`/`skill-resolver.ps1` 棄用根目錄 `skills/` 分支。
  - 視需要整併過度碎片化的領域 Skill 參考檔並泛化 `check_skill_contracts.py:153`。

## 驗證結果與限制
- `03_Police-Image-Toolkit`、`09_PaperSwitch`：`git diff --check` 通過（僅修改 Markdown 治理文件）。
- `04_Photo-Report-Generator`、`07_auto-learning-bot`：`git diff --check` 與 `scripts/qa.ps1` 通過。
- `08_Financial-Data-Parser`：`git diff --check`、`npm test` 與 `scripts/qa.ps1` 通過（Worker 同步檢查通過、26/26 測試通過）。
- `11_Calendar-Card-App`：`git diff --check`、`npm test`（29/29 通過）與 `scripts/qa.ps1` 通過。
- `15_Daily-Drink-Calculator`：`git diff --check` 與 `node --test tests/recipes.test.mjs` 通過（14/14 通過）。
- `21_LPR-Track-Analyzer`：`git diff --check` 與 `node --test tests/analyzer.test.js` 通過（13/13 通過、1 項外部實檔略過）。
- `design-system`：`node mobile-series/scripts/validate-tokens.mjs` 通過（115 Tokens、14 組 WCAG 對比、3 專案 CSS／Manifest 對齊全數 PASS）。
- 第一波歷史紀錄（v8.11 憲法、Hook 工具與同步腳本）保留於提交 `29b49d6` 及其前版 `HANDOFF.md`。
