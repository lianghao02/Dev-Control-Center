# 版本發布把關、變更日誌與 Release Note 規範 (Release & Changelog)

本文件為 LiangHao 全生態系發布標準、**單一最新版淨空原則**、Release Note 文案與 `CHANGELOG.md` 格式之唯一真理來源。

---

## 1. 語意化版本與同步對齊

- 遵循 `vMajor.Minor.Patch`：`Patch`（修復／微調／文件）、`Minor`（向後相容新功能／優化）、`Major`（不相容架構升級）。
- 發布前必須同步更新所有版本宣告處（`version.txt`、`package.json`、`tauri.conf.json`、`.csproj`、`pyproject.toml`、`README.md` 標題與下載檔名、頁尾版本字串、打包腳本預設值與 `CHANGELOG.md`）。

---

## 2. 發布把關清單 (Release Gates)

正式建立發行版或推送 Release 前逐項核對：

- [ ] **Gate 1 — Git 潔淨度**：Working Tree 完全 Clean，分支與遠端對齊，無未追蹤暫存檔。
- [ ] **Gate 2 — 自動化測試**：核心測試套件 100% 通過。
- [ ] **Gate 3 — 本機與乾淨環境驗收**：
  - 桌面／可攜發行包可快速啟動無異常。
  - 跨電腦或 Portable 發行須完成 Fresh Environment 驗收：換目錄、非原開發磁碟、不同 Windows 使用者名稱及含中文／空白路徑皆可啟動；不依賴 IDE、未記錄的全域套件或殘留環境變數；Portable 版免裝開發環境；缺少執行環境時提供明確指引。
  - 支援 Windows 10／11 的桌面或可攜應用，須依 [Windows 雙系統清單](../../windows-tool-ux/checklists/windows-compatibility.md) 用同一發布包分別驗收（缺實機證據時標示待本機驗證）。
- [ ] **Gate 4 — 版本號與變更日誌一致**：
  - `CHANGELOG.md` 已完整記載本版里程碑與亮點。
  - 在 `00_Dev-Control-Center` 執行 `python scripts/check_release_versions.py <專案編號>`，確認輸出 `OK`（出現 `ERR` 不得發布）。
- [ ] **Gate 4a — 標記與展示同步（發布後）**：
  - 建立 annotated tag（`vX.Y.Z`）並推送（網頁型專案即使無附件也要打 tag 並註明對應提交）。
  - 在 `00_Dev-Control-Center` 執行 `python scripts/check_release_versions.py --online` 確認 tag 與 GitHub Release 未落後。
  - 在 `13_Project-Hub` 執行 `python scripts/sync_projects.py --mode fallback` 同步更新展示版本（新公開作品一併補卡片）。
- [ ] **Gate 4b — 單一最新版淨空原則**：
  - 新版發布包完成實測驗證**前**，暫留舊版 Release 作為還原退路。
  - 確認新版實機運作正常**後**，主動清理舊版 GitHub Release、舊 Tag 與舊 `dist/` 產物，每個 Repository 僅保留唯一最新版（完整變更歷程留存於 `CHANGELOG.md`）。
- [ ] **Gate 5 — 機敏資料與路徑安全**：無金鑰、Token、密碼或本機個人絕對路徑硬編碼。

---

## 3. Release Note 寫作規範

> **語氣與證據底線**：文字應專業清晰且具發布感，但所有效益、效能數據與技術宣稱必須由實際程式碼異動或實測結果支持，嚴禁空泛誇大詞彙。

- **100% 標準台灣繁體中文**：快取、本機、預設、資料夾、伺服器、後端、記憶體、登錄檔。
- **痛點對比解法**：先講原本的現場痛點或邊界問題，再說明本版用什麼機制解決與實際效益。
- **視覺排版**：大段落與特色標頭適量使用 Emoji（🏆、✨、⚡、🛡️、🔍、📦）；重點詞與實測數據加粗；檔案路徑、副檔名與指令以反引號包覆。

### 標準發布文案結構

```markdown
## 🏆 vX.X.X 里程碑：[10 字以內核心總結]

（第一段：簡明宣告本版最關鍵的新功能或修復。）
（第二段：說明原本遇到的現場痛點，以及本版透過何種機制改善。）

## ✨ 重點更新特色

[Emoji] **[功能名稱（技術亮點）]**：
- 實作細節（做了哪些邏輯調整、呼叫什麼 API 或機制）
- 效益與表現（達成什麼穩定度、解決什麼潛在問題）
```

---

## 4. `CHANGELOG.md` 格式規範

遵循 [Keep a Changelog](https://keepachangelog.com/zh-TW/1.0.0/) 結構，一律以 **無 BOM 的 UTF-8** 儲存：

```markdown
# 📝 更新日誌 (CHANGELOG)

## 🏆 vX.X.X (YYYY-MM-DD)
- **核心架構更新**：<一行摘要>
- **環境優化**：<具體說明>
- **修復與重構**：<具體說明>
```

---

## 5. 發布驗收報告簡式 (Release Report)

交付結案時整理：**發布資訊**（專案全名／版本／Commit SHA／日期）➜ **Release Gates（Gate 1～5、4a、4b）逐項結果** ➜ **產出物清單**（發行檔名＋SHA256 Checksum）➜ **核心變更摘要**。
