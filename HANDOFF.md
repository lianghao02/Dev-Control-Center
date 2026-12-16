# HANDOFF

## 核心元資料
- **Repository**：lianghao02/Dev-Control-Center
- **Branch**：main
- **Commit SHA**：本輪提交（繼 `b08ad69` 後之第一波治理整併與 v8.11 交付）
- **Skill Version**：v1.0.0
- **Task Type**：AUDIT / IMPROVE / HANDOFF
- **Local Path Hint**：00_Dev-Control-Center

## 目前狀態
可交付（第一波全數完成、本機 Antigravity 與 Codex 已同步部署、全套自動化測試通過，並已提交推送至 `origin/main`）。

## 本輪已完成與異動
1. **全域憲法升級至 `v8.11`（`configs/AGENTS.md`）**：
   - 第 0 節補上「白話優先與不盲從（反迎合）」，要求先講實際影響、產品介面禁工程黑話，且遇引導式提問不得一味附和。
   - 第 1.5 節統一全生態系三色分級（🔴 阻斷／🟡 重要／🟢 改善建議），移除與 P0–P3 並存的衝突。
   - 第 2 節補上「使用者手動貼上之終端指令必帶切換目錄或完整路徑」，並精準化第三方外掛防線（區分未經審計外部黑箱外掛與使用者自維可還原本機套件）。
   - 第 3 節新增「提案收斂與主推先行（禁湊陪跑選項）」，有明確最佳解（含綜合版）直接端 1 套主推，僅互斥分歧時才列 2～3 方案並以三色燈號維度表取代偽精準數字分。
   - 第 4.2 節升級「對話過長提醒與切換（白話分級）」，支援 Antigravity 一鍵改名＋開新對話（補齊 `00_Dev-Control-Center/configs/hooks/session-handoff.mjs` 路徑與 `hooks.json` 反查指引）及 Codex 純文字降級。
2. **對話健康度 Hook 與一鍵改名開新對話工具（本輪首次納入版控）**：
   - 新增 `configs/hooks.json`（Antigravity `PreInvocation` Hook 設定，搭配 `sync_codex.ps1` 部署與 `-SkipHooksConfig` 參數）。
   - 新增 `configs/hooks/session-handoff.mjs`（零外部相依 `node:http`/`node:https` 呼叫 `ConversationService`，先建立新對話並驗證 `newId` 再改舊對話避免半殘、保留舊標籤並補 `handed-off`、`--no-rename` 仍繼承 `environmentId`、補齊 IPv6 去括號與 `--timeout`、`GetConversation` 失敗明確警告）。
   - 新增 `configs/hooks/session-health-guard.mjs`：採增量 `lastByteOffset` 分塊讀取＋字串預過濾（避免大檔撞 5 秒 Hook 逾時）、狀態檔原子寫入、環境變數正整數防呆、`/compact` 回落自動下修重提醒基準，並依 176 串實測校準門檻（`warnSteps: 400`、`critSteps: 750`、`reRemindDeltaSteps: 200`）與全繁中白話分級提示。
   - 新增 `scripts/tests/test_session_handoff.mjs`（涵蓋 RPC 順序、失敗不誤改舊對話、`--no-rename` 環境繼承、增量讀取、`/compact` 重提醒與步數門檻驗證）。
3. **解除 4 處跨 Skill 規則衝突與過時參照**：
   - 統一「單一最新版淨空原則（驗證通過前暫留回滾、通過後清舊 Release／舊 Tag／舊 `dist/`）」於 `release-policy.md`、`release-project.md`、`release-gate.md`、`python-environments.md` 與 `windows-tool-ux/SKILL.md`。
   - 統一嚴重度標籤與無假分數評分表於 `agent-execution.md`、`audit-project.md`、`templates/handoff.md`、`templates/project-scorecard.md`、`project-product-assessment.md`、`lianghao-playbook/references/preferences.md`，並同步 `handoff-project.md` 納入 Antigravity 切換流程。
   - 修正 `project-planning/agents/openai.yaml` 過時觸發描述與 `product-design/references/ai-interface-patterns.md` 斷裂章節引用。
   - 更新 `lianghao-playbook`（`SKILL.md`、`project-blueprints.md`、`anti-patterns.md`、`problem-solutions.md`）納入 `23_Local-Keep-Notes`（21 個專案）、對齊視覺雙家族口徑、補錄 File System Access 重開機授權防呆並移除「無縫」用語；同時已透過 `git merge --ff-only origin/main` 合併 PR #2（`design-and-regression-checklist.md`）。
4. **修復 3 項核心腳本與清冊缺陷（含金魚壓測加固）**：
   - 修復 `scripts/sync_codex.ps1`：支援 `configs/hooks.json` 部署與 `-SkipHooksConfig`；`Sync-ManagedItem` 改回傳物件根治 `-CheckOnly` 吞輸出與誤判 `$manifestDirty`（含首次納管同名檔寫入 Manifest）；新增路徑正規化（尾斜線＋磁碟代號大寫）與下架 Skill 第一層子目錄安全清理（含本機修改比對與 ReparsePoint 保護）。
   - 修復 `scripts/verify-agent-environment.ps1`：以實際雜湊比對驗證 Antigravity（`AGENTS.md` + `hooks.json`，支援 `-SkipHooksConfig`、磁碟代號正規化與缺中央檔報錯）與 Codex（`AGENTS.md`）全域設定。
   - 補齊 `development-repositories.json` 缺漏之 3 個 Git 專案（`15_Daily-Drink-Calculator`、`21_LPR-Track-Analyzer`、`23_Local-Keep-Notes`，全清單達 20 個 Repo），並同步更新 `IMPROVEMENTS.md`。

## 尚未完成（留待下一輪第二波）
- **🔴 阻斷（必須修）**：無。
- **🟡 重要（建議下輪新對話處理）**：
  - 補齊 `21_LPR-Track-Analyzer` 與 `design-system` 之 `AGENTS.md`，以及 `15_Daily-Drink-Calculator` 之 `HANDOFF.md`。
  - 修正 6 個專案過時或矛盾的 `AGENTS.md`（`03`、`04`、`07`、`08`、`09`、`11`）。
- **🟢 改善建議（可做可不做）**：
  - 清理受版控歷史備份 `configs/backups/AGENTS.workspace-root-20260812.md`、工作區空目錄 `.codex\` 與 `sync_codex.ps1`/`skill-resolver.ps1` 棄用根目錄 `skills/` 分支。
  - 視需要整併過度碎片化的領域 Skill 參考檔並泛化 `check_skill_contracts.py:153`。

## 驗證結果與限制
- `scripts/sync_codex.ps1`、`scripts/verify-agent-environment.ps1`：UTF-8 BOM 驗證通過。
- `scripts/sync_codex.ps1 -CheckOnly`：完整輸出 33 項目標（12 Pending / 21 Current）。
- `scripts/sync_codex.ps1 -Execute`：首次同步 12 項並寫入 Manifest；二次重跑為 0 項非 Current（冪等無誤判）。
- `node scripts/tests/test_session_handoff.mjs`：PASS（6/6）。
- `py -3 scripts/tests/test_skill_contracts.py`：PASS（8/8）。
- `scripts/verify-agent-environment.ps1`：ALL PASS（29 個 Skill 目標＋雙方 `AGENTS.md`＋`hooks.json` 全數一致）。
- `scripts/tests/test_skill_environment.ps1`：PASS（8/8）。
- `scripts/tests/test_v16_acceptance.ps1`：PASS（11/11，已涵蓋 20 個受管 Repo 且 `check_release_versions.py` 0 矛盾）。
- `scripts/tests/test_git_status.ps1`：ALL PASS。
- 已完成 `git commit` 與 `git push` 至 `origin/main`。
