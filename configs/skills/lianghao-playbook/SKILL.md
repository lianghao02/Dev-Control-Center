---
name: lianghao-playbook
description: LiangHao 跨 21 個專案與實戰對話提煉之個人開發手冊（Codex、Antigravity 共用）。在啟動新專案、規劃 UI/UX 與互動手感、評估技術架構與離線交付模式、對照既有標竿專案複用解法、避開歷史踩雷反模式，或對齊個人溝通交付習慣與雙 Agent 分工默契時使用；不取代全域 AGENTS.md 或 lianghao-development 之治理流程。
---

# LiangHao 個人實戰開發手冊（Playbook）

本 Skill 沉澱自 `00`～`23` 共 21 個實際專案與歷史開發對話，專門補充全域 `AGENTS.md`（治理紅線）與 `lianghao-development`（AUDIT／EVALUATE／FIX／IMPROVE／RELEASE／HANDOFF 流程）之外的**個人實戰偏好、已驗證工程套路、標竿專案對照與歷史反模式**。

## 1. 開發前快速定錨（先選對路再寫碼）

1. **先查標竿再造輪子**：動手前先讀 `references/project-blueprints.md`，依題型對齊既有已驗證專案的架構骨架與部署型態。
2. **先對齊視覺與互動家族**（個人既有系列工具預設沿用下方兩大視覺家族，免每案重跑風格選型；僅在使用者明確要求探索新視覺或獨立風格改版時，才依 `product-design` 先比 2～3 個可查證案例）：
   - 手機／日常輕工具：直接接入 `design-system`（`mobile-series` 暖紙手帳風＋底部導航＋Bottom Sheet），只換 `[data-series-app]` 主色。
   - 桌面／分析／公務／教育工具：視情境採「2D 日系 Q 版／文具工坊厚框高對比」或「簡潔手帳風」，**視覺可風格化但文案必須白話直白、絕不把業務功能中二化**。
3. **交付型態優先序（依現場限制）**：
   - 能用純靜態離線 HTML／GitHub Pages PWA 解決，不硬包桌面安裝檔（參考 `[04]`、`[15]`、`[21]`、`[22]`）。
   - 公務機需本機原生高效能或 Office／Win32 整合，採 C# `.NET 8` WPF 單檔（`[03]`、`[09]`、`[19]`）；高防毒敏感 Python 工具採 `RUN.bat` + `.venv`（`[14]`）或 `Launcher.cs` + `python_embed -s`（`[01]`、`[07]`）。
4. **預設行為默契**：
   - 方向未定或大改版先維持**唯讀討論**，定案再改碼；交付採「白話三段式（改了什麼與影響 → 怎麼實測 → 刻意未動什麼）」與紅／黃／綠實證分級。
   - 公開工具表單一律「初始空白＋灰階範例＋本機記憶」，不寫死個人資料；新純 Web 工具完成後預設對齊「貼切中文名 → README → GitHub Pages 驗證 → 上架 `13_Project-Hub`」。
   - 正式發行新版並確認實測可用後，清掉舊版 Release／舊 Tag／舊 `dist/`（驗證通過前暫留作回滾退路），維持唯一最新版。

5. **將歷史問題轉成當次驗收**：新介面、重構或影響資料、同步、離線、打包的修訂，從[設計原則與回歸檢核](references/design-and-regression-checklist.md)挑出與改動相關的項目。動手前記下正常入口、既有行為與要重跑的失敗情境，交付時記錄版本、環境及結果。

## 2. 按需載入參考文件（切勿一次全讀）

依當前任務類型只讀取對應檔案：

| 當前任務情境 | 必讀參考文件 | 涵蓋重點 |
| :--- | :--- | :--- |
| 對齊個人溝通、UI 口味、交付節奏、雙 Agent（AGY ↔ Codex）協作與 `/swarm` 前哨條件 | `references/preferences.md` | 視覺雙家族、白話回報、單鍵操作手感、上架與 Release 慣例、鎖檔邊界契約 |
| 查詢「這個新題目或功能該參考哪個既有專案」與全生態系技術棧分佈 | `references/project-blueprints.md` | 按題型速查表、全部 21 個專案定位／技術棧／核心亮點總表 |
| 處理 `file://`、PWA、Word/PDF/COM、防毒更新、公務自動化、PyAV／AI 追蹤、Colab 或遊戲引擎等具體難題 | `references/problem-solutions.md` | 五大領域跨專案高頻痛點與已驗證標準解法（附專案代號） |
| 規劃新功能，或修訂後需確認資料、操作或發行行為維持正確 | [設計原則與回歸檢核](references/design-and-regression-checklist.md) | 依改動類型選擇案例、回歸檢查及交接範本 |
| 規劃架構、重構、設計介面或審查方案前，快速掃描不能再踩的地雷 | `references/anti-patterns.md` | 歷史被淘汰／被打槍／造成現場故障的反模式清單與替代方案 |

## 3. 與既有共用 Skills 的協作邊界

- **流程與發版門檻** ➔ 依 `lianghao-development` 與 `release-notes`。
- **UI/UX 審查方法** ➔ 搭配 `product-design`（本手冊提供 LiangHao 個人視覺口味與實例）。
- **公務文件／Windows 桌面／原始資料保護／遊戲規格通用標準** ➔ 搭配 `taiwan-office-automation`、`windows-tool-ux`、`safe-data-processing`、`game-design`（本手冊補充真實專案踩過的具體解法與例外）。
