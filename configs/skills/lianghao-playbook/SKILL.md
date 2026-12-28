---
name: lianghao-playbook
description: LiangHao 跨 21 個專案提煉之個人實戰解法庫與設計手冊（Codex、Antigravity 共用）。在啟動新專案、實作純 Web／PWA、file:// 雙擊離線開啟、Service Worker 快取隔離、Windows 免安裝打包（WPF／python_embed／PyInstaller）、Office COM、PDF 壓縮、PyAV 影音、Colab 批次封存、建置輕量診斷日誌與錯誤追蹤機制、套用暖紙手帳／2D 文具工坊視覺家族、對照既有標竿專案或避開歷史踩雷反模式時使用；不取代全域 AGENTS.md 或 lianghao-development 之治理流程。
---

# LiangHao 個人實戰開發手冊（Playbook）

本 Skill 沉澱自 `00`～`23` 共 21 個專案與實戰經驗，專門補充全域 `AGENTS.md`（治理紅線）與 `lianghao-development`（工作流與發布標準）之外的**已驗證工程處方、標竿專案對照、個人介面口味與歷史避雷清單**。

## 1. 開發前快速定錨

1. **先查標竿再造輪子**：動手前先讀 [跨專案標竿藍圖](references/project-blueprints.md)，依題型對齊既有已驗證專案的骨架、交付型態與測試基線。
2. **視覺家族作為起點（不取代選型規範）**：
   - 既有系列工具可優先對照兩大自家視覺家族作為候選基準之一：**暖紙手帳觸感系**（`design-system/mobile-series`，換 `[data-series-app]` 主色）或 **2D 文具工坊厚框高對比系**（視覺可風格化，文案必須白話直白、嚴禁功能中二化）。
   - 若屬**全新獨立風格產品或重大視覺改版**，仍須依 `product-design` 之 [風格探索與遊戲風 UI](../product-design/references/style-and-game-ui.md) 比較 2～3 個可查證外部案例，不因有既有家族就跳過選型。
3. **交付型態優先序**：
   - 能用純靜態離線 HTML／GitHub Pages PWA 解決，不硬包桌面安裝檔（參考 `[04]`、`[15]`、`[21]`、`[22]`）。
   - 公務機需本機原生高效能或 Office／Win32 整合，採 C# `.NET 8` WPF 單檔（`[03]`、`[09]`、`[19]`）；高防毒敏感 Python 工具採 `RUN.bat` + `.venv`（`[14]`）或 `Launcher.cs` + `python_embed -s`（`[01]`、`[07]`）。
4. **個人交付默契**：
   - 公開工具表單一律「初始空白＋灰階範例＋本機記憶」，絕不寫死個人資料；新純 Web 工具定型後對齊「貼切中文名 ➜ README ➜ GitHub Pages 驗證 ➜ 上架 `13_Project-Hub`」。
   - 發版門檻、Release Note 與單一最新版淨空原則統一依 `lianghao-development` 之 [發布把關與變更日誌](../lianghao-development/references/release-and-changelog.md) 執行。
5. **把歷史踩雷轉成當次回歸驗收**：動手前從 [設計原則與回歸檢核](references/design-and-regression-checklist.md) 挑出與本次改動相關的失敗情境，先記基線、改後重跑。

## 2. 按需載入參考文件（切勿一次全讀）

| 當前任務情境 | 必讀參考文件 | 涵蓋重點 |
|:---|:---|:---|
| 對齊視覺雙家族、單鍵操作手感、RWD 雙態、上架慣例與 AGY↔Codex／`/swarm` 默契 | [個人偏好與協作慣例](references/preferences.md) | 視覺家族細節、空間密度、資料透明、雙 Agent 鎖檔邊界 |
| 查詢「這個新題目該參考哪個既有專案」與全生態系技術棧 | [跨專案標竿藍圖](references/project-blueprints.md) | 13 題型速查表、全部 21 專案＋`design-system` 定位與亮點 |
| 處理 `file://`、PWA／SW 快取、前端報表、地圖、Firebase 或公務網站自動化 | [Web 與公務自動化解法庫](references/solutions-web-and-office.md) | 純前端離線、OpenXML、Leaflet、雲端同步、Bookmarklet 與 LLM 填答 |
| 處理 WPF、Office COM、PDF 壓縮、防毒鎖檔、PyAV、Colab 或 HTML5 遊戲引擎 | [桌面、Python 與遊戲解法庫](references/solutions-desktop-python-game.md) | Win32／COM、三態搬移、PyAV 四路徑、多封存配對、零 DOM 遊戲引擎 |
| 規劃新功能或修訂後，確認資料、操作或發行行為未回歸 | [設計原則與回歸檢核](references/design-and-regression-checklist.md) | 8 大改動類型回歸驗收表與交接檢核貼片 |
| 建置專案錯誤攔截、診斷出口、輪替日誌或減少截圖猜錯 | [輕量診斷黑盒子與日誌規範](references/diagnostics-and-logging.md) | Web／Python／C# 診斷摘要格式、全域攔截、脫敏紅線與 `[DBG-TMP]` 紀律 |
| 規劃架構、重構、設計介面或審查前，快速掃描不能再踩的地雷 | [歷史反模式與踩雷禁區](references/anti-patterns.md) | 五大領域真實踩坑案例與正確替代方案 |

## 3. 與其他共用 Skill 的協作邊界

- **治理流程、實作規劃、交付前檢查與發版** ➔ `lianghao-development`
- **UI／UX 審查、案例比較與遊戲風工具規範** ➔ `product-design`
- **公務文件／Windows 桌面／原始資料保護／原生遊戲規格** ➔ `taiwan-office-automation`、`windows-tool-ux`、`safe-data-processing`、`game-design`
