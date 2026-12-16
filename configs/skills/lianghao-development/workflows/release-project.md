# RELEASE 專案發布流程 (Release Workflow)

## 發布檢核道門 (Release Gates)
1. **Git 潔淨與同步檢核**：
   - Working Tree 為 Clean 狀態。
   - 分支已與遠端對齊，無衝突或遺漏提交。
2. **完整測試與建置驗收**：
   - 執行全套自動化測試，通過率 100%。
   - 若為桌面或可攜應用，完成建置並於跨路徑／乾淨環境驗證可正常啟動（詳見 [發布清單](../checklists/release-gate.md)，其中包含適用的 Windows 10／11 雙系統驗收）。
3. **版本號與文件更新**：
   - 同步更新所有版本宣告檔、`README.md` 與 `CHANGELOG.md`（文案與格式依 `release-notes` Skill 規範）。
   - 於 `00_Dev-Control-Center` 執行 `python scripts/check_release_versions.py <專案編號>` 確認無 `ERR`。
4. **機敏資訊與路徑檢驗**：
   - 確認發布檔案未包含任何敏感資訊或本機個人絕對路徑。
5. **標記、展示同步與舊版淨空 (Gate 4a / 4b)**：
   - 發布後建立 annotated tag（`vX.Y.Z`）並推送（網頁型專案亦同）。
   - 執行 `check_release_versions.py --online` 核對 tag 與 Release 不落後，並同步更新 `13_Project-Hub` 展示版本（新專案一併新增卡片）。
   - 確認新版實測可用後，清理舊版 GitHub Release、舊 Tag 與舊 `dist/` 產物（驗證通過前先保留舊版作為回滾退路）。
6. **產出發布報告**：
   - 依 `templates/release-report.md` 產出發布總結。
