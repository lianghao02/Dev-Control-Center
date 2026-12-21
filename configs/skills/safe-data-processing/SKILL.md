---
name: safe-data-processing
description: 使用者原始資料安全處理標準技能庫。提供檢視優先 (Inspect)、模擬預覽 (Preview)、複製優先 (Copy)、衝突處理 (Collision)、重複偵測 (Duplicate) 與隔離區 (Quarantine) 機制，確保相片、音訊、影片、CSV/Excel 等使用者原始資產零損壞。批次改名、搬移、整理資料夾、去除重複、刪除或覆寫使用者檔案前使用。
---

# 🛡️ Safe Data Processing Skill

本技能提供處理使用者原始資料（大量多媒體、Takeout 封存、批次改名、資料清理與歸檔搬移）之安全防護準則；完整規格、檢核清單與程式碼範例見 [原始資料安全處理指南](references/safe-data-guide.md)。

## 核心處理防線

1. **五步標準流程**：
   `Inspect（檢視盤點）➜ Preview / Dry Run（模擬預覽）➜ Copy（複製處理）➜ Verify（筆數／雜湊驗收）➜ Optional Move / Delete（選擇性清理）`
2. **操作優先序**：`Copy（安全預設） > Move（驗證目標完整再清來源） > Delete（強制確認＋優先移回收筒）`。
3. **來源目錄唯讀保護**：檔案控制代碼預設唯讀，輸出寫入目標目錄或 `_processed/`，不在來源原地更名／覆寫／解壓（除非規格明確定義且已完成二次確認＋目標驗證）。
4. **同名衝突禁覆寫**：未確認絕不覆寫，明定策略：`Version Suffix`（預設自動序號）、`Skip`、`Compare Hash`、`Quarantine` 或對話框確認。
5. **多維重複判定**：嚴禁僅憑檔名相同判定重複；須依「大小 ➜ 頭尾快速雜湊 ➜ 全檔 SHA-256」判定完全重複；EXIF／感知雜湊（pHash/dHash）僅標註疑似重複，不得自動刪除。
6. **隔離與交易日誌**：格式損毀、含危險巨集、超長／非法檔名或疑義檔案移入隔離審查區（如 `Quarantine/`、`Review/`）並寫清單日誌，不靜默丟棄；大規模搬移／改名記錄 JSON/CSV 交易日誌支援原路退回。
7. **跨 Skill 協作**：大型多封存分卷配對、成對媒體綁定與 `.part` 原子寫入實例可參考 `lianghao-playbook`（`[14]`）。
