# HANDOFF 跨 Agent 交接流程 (Handoff Workflow)

## 核心原則：無路徑依賴之連續性交接
1. **鎖定交接元資料**：
   - `Repository Full Name`
   - `Branch`
   - `Commit SHA`
   - `Skill Version`
   - `Task Type`
   - *（本機絕對路徑僅作參考資訊，不得作為唯一辨識依據）*
2. **整理工作狀態**：
   - 當前狀態（可交付 / 進行中 / 待驗證 / 阻塞）。
   - 已完成項目與刻意未修改項目。
   - 驗證結果（已執行實測與證據、尚未驗證、已知風險）。
3. **更新專案 HANDOFF.md**：
   - 依照 `templates/handoff.md` 標準結構填寫。
   - 確保下一個 Agent 能從斷點直接平順接手。
4. **對話改名與開新對話（Antigravity 環境選用）**：
   - 若於支援對話管理 API（`ANTIGRAVITY_LS_ADDRESS`）之 Antigravity 環境且本階段告一段落或使用者主動要求切換，依全域憲法 §4.2 擬好新、舊標題並用 `ask_question` 彈出 4 選 1 白話切換卡片，確認後務必透過**內建終端機（如 `run_command`，勿用 MCP 殼層工具）**執行 `00_Dev-Control-Center/configs/hooks/session-handoff.mjs`（若工作區內無該目錄，先讀 `%USERPROFILE%\.gemini\config\hooks.json` 取 `session-health-guard.mjs` 同目錄路徑；參數對應：① `--old-title --new-title`、② 再加 `--prompt`、③ `--old-title --rename-only`、④ 不執行），並附上 `[前往新對話](conversation://<id>)` 連結。
