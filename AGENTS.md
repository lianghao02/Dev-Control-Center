# 00_Dev-Control-Center Agent 開發規範

本專案遵循目前有效之全域開發憲法；本檔僅定義專案專屬規則與例外。

---

## 1. 專案核心定位與治理邊界
- **中央開發中樞定位**：
  - 本專案本質為 **AI 規範總部與專案工具清冊**：涵蓋多專案 Git 安全同步、Codex / Antigravity 全域規則部署源、共用 Skills 倉庫與 Windows 環境檢查腳本庫；各桌面應用的建置與打包由各自專案維護。
  - **中央控制中心不得兼任作品展示網站**；公開專案展示、Demo 與 GitHub Pages 部署已獨立由 `13_Project-Hub` Repository 負責。
  - 全域開發憲法之唯一編輯源為 `configs/AGENTS.md`；Skills 來源為 `configs/skills/`，並依 `configs/skills-manifest.json` 進行分流。

---

## 2. BAT 與腳本生態邊界
- **BAT 薄啟動器原則**：
  - 根目錄只保留單一入口 `0_開發中樞.bat`（呼叫 `scripts/dev-hub.ps1`），必須維持「薄啟動器」架構：僅負責工作目錄鎖定、PowerShell 呼叫與必要暫停。
  - 所有實質同步、比對、編譯與錯誤捕捉，必須留在 `scripts/*.ps1`。
- **編碼防禦與路徑動態化**：
  - 所有 PowerShell 腳本開頭必須強制設定 UTF-8 編碼環境（`[Console]::OutputEncoding = [Text.Encoding]::UTF8`）。
  - 路徑計算一律優先使用 `$PSScriptRoot` 與 `Join-Path`，嚴禁寫死特定使用者的本機個人路徑。

---

## 3. 同步與安全防線
- **未提交變更防護**：
  - 多專案 Git 同步只由 `scripts/workspace_sync_hub.ps1` 負責；不得再新增平行的同步腳本，或在其他介面自行實作 Git 同步。
  - 同步工具掃描到專案有未提交之工作區變更時，必須主動略過（Skip）並列出提示，**絕對禁止強制 checkout、stash 或覆寫未提交程式碼**。
- **配置部署檢核流程**：
  - 變更全域憲法或共用 Skills 後，必須先執行：
    ```powershell
    powershell -ExecutionPolicy Bypass -File scripts\sync_codex.ps1 -CheckOnly
    ```
  - 確認差異無誤後，始得以 `-Execute` 正式同步部署至本機各 Agent 環境。

---

## 4. 共用 Skill 唯一來源
- 本專案維護全生態系標準規範 Skill：`configs/skills/lianghao-development`（Canonical Source）與其動態探索工具 `scripts/skill-resolver.ps1`。
- 禁止於其他專案複寫或拷貝完整 Skill 內容。
- **`skill-creator` 跨平台提醒**：`skill-creator` 依 `configs/skills-manifest.json` 屬 `antigravityOnly`；Codex 工作階段若需新增、整併或驗證 Skill，須直接先讀 `configs/skills/skill-creator/SKILL.md` 再動手，並執行 `python scripts/check_skill_contracts.py` 驗收。
