---
name: lianghao-development
description: LiangHao 跨 Agent 軟體工程、專案治理與發布標準（Codex、Antigravity 共用）。在 LiangHao 個人開發專案進行健康檢查（AUDIT）、定位評估與引導式產品探索（EVALUATE）、大型跨模組實作規劃（IMPLEMENTATION_PLAN）、修 Bug（FIX）、架構或體驗改善（IMPROVE）、提交／推送／建 PR 前交付檢查、撰寫 Release Note 與更新 CHANGELOG、打包發布（RELEASE）或跨 Agent 交接（HANDOFF）時使用。
---

# 🛡️ LiangHao Development Standard Skill (v1.0.0)

本技能為 LiangHao 個人開發生態系之工程治理與交付標準，由 `00_Dev-Control-Center/configs/skills/lianghao-development/` 作為唯一 Canonical Source 維護。

## 1. 核心原則與安全邊界

1. **環境可攜性（Zero Hard-coded Paths）**：嚴禁硬編碼固定磁碟或個人目錄；路徑解析依序走 `LIANGHAO_SKILL_HOME` ➜ `%USERPROFILE%\.lianghao\config.json` ➜ 鄰近目錄探索。
2. **單一真理來源**：本目錄為唯一維護源；各專案 `AGENTS.md` 僅保留專案專屬邊界與驗證指令，不複製全域憲法或整份 Skill。
3. **安全底線**：未經當次明確同意，嚴禁 `git commit`、`git push`、Force Push、`reset --hard` 或抹除未提交修改；`AUDIT` 與產品探索模式預設唯讀，不改動 Repository。
4. **跨 Skill 協作指路**：
   - 新啟動純 Web／PWA、免安裝打包、SW 快取、`file://`、Office COM、PyAV 或遇跨專案常見踩坑前，先按需對照 `lianghao-playbook` 複用既有解法與防雷清單。
   - 涉及全新 UI、整體視覺改版或遊戲風格工具介面時，交由 `product-design`（特別是 [風格選型與遊戲風 UI](../product-design/references/style-and-game-ui.md)）處理。
   - 網頁互動實測交由 `webapp-testing`；Windows 桌面 UX 與 Win10／11 雙系統驗收交由 `windows-tool-ux`。

## 2. 六大任務型態與檔案導覽

| 任務型態 | 分類 | 目標與邊界 | 對應參考文件 |
|:---|:---|:---|:---|
| **AUDIT** | A. 唯讀檢查 | 檢視 Git、測試、文件漂移與機敏資料（零修改） | [日常任務與交付前檢查](references/task-workflows.md) |
| **FIX / IMPROVE** | B. 修正／改善 | 重現定位、最小修改、數據驗證與提交前檢核 | [日常任務與交付前檢查](references/task-workflows.md) |
| **EVALUATE / PLAN** | D. 探索與規劃 | 專案評估卡、開源參照、引導探索或跨階段實作計畫 | [產品探索與實作規劃](references/product-discovery-and-planning.md) |
| **RELEASE** | C. 發布交付 | 版本一致性、發布把關清單、Release Note、`CHANGELOG.md` 與舊版淨空 | [發布把關與變更日誌](references/release-and-changelog.md) |
| **HANDOFF** | C. 跨 Agent 交接 | 更新單一 `HANDOFF.md`（必要時切換新對話） | [日常任務與交付前檢查](references/task-workflows.md)＋[交接範本](templates/handoff.md) |

## 3. 跨 Agent 交接必備五項元資料

交接不以本機絕對路徑為主要識別，統一以五項元資料鎖定情境（完整格式見 [templates/handoff.md](templates/handoff.md) 與 [examples/sample-handoff.md](examples/sample-handoff.md)）：

1. **Repository Full Name**（例如 `lianghao02/PaperSwitch`）
2. **Branch**（例如 `main`）
3. **Commit SHA**（例如 `a687db` 或「未提交」）
4. **Skill Version**（例如 `v1.0.0`）
5. **Task Type**（`AUDIT` / `EVALUATE` / `FIX` / `IMPROVE` / `RELEASE` / `HANDOFF`）

## 4. 按需選讀清單

- [references/task-workflows.md](references/task-workflows.md)：文件權威劃分、三色分級與停止條件、AUDIT／FIX／IMPROVE／HANDOFF 步驟、交付前檢查（提交／推送／PR）與任務指派簡式。
- [references/product-discovery-and-planning.md](references/product-discovery-and-planning.md)：七大維度專案評估卡、開源三級參照、六大處置出口、動態問卷產品探索（11 項決策摘要）與跨階段 `IMPLEMENTATION_PLAN.md` 規劃規範。
- [references/release-and-changelog.md](references/release-and-changelog.md)：語意化版本、發布把關清單、版本一致性檢查、單一最新版淨空原則、Release Note 寫作與 `CHANGELOG.md` 格式、發布報告範本。
- [references/env-and-safety.md](references/env-and-safety.md)：Windows 動態路徑／薄 BAT／編碼防衛、Python `.venv` 與 embedded 隔離修復、機敏資料與公務案件隔離紅線。
