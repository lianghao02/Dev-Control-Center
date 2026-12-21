---
name: game-design
description: 遊戲架構設計、核心玩法循環、狀態機邏輯、工業級 GDD 規格與遊戲 UI/UX 規範。整合主機/PC/手遊三大介面庫（Interface In Game、Game UI Database、GameUI Net）與網頁遊戲（Web/HTML5）三大規範（Poki、CrazyGames、Itch.io），涵蓋 HUD、選單排版、抽屜式佈局、微互動與極端邊界防護設計。適用於本機與 Web 遊戲企劃、機制推導、介面設計與規格書產出。
---

# 🎮 遊戲架構設計與 UI 專家技能庫 (Game Architecture & UI Skill)

本技能提供遊戲系統設計、核心邏輯推導、數值與狀態完整循環設計，並依據專業遊戲 UI 規範與實務範本，產出具備工業級標準的遊戲設計文件（GDD）與介面規格書。針對本機遊戲（PC/Console）大畫布與網頁遊戲（Web/HTML5/WebGL）受限空間分別提供架構規範；網頁遊戲約束細節見 [Web 遊戲架構與 UI 約束附錄](references/web-game-constraints.md)。

---

## 1. 角色定位與核心任務

在涉及遊戲企劃、機制推導與介面設計時，作為使用者的設計協同智庫：
- 推導嚴密的遊戲底層邏輯架構與狀態轉移。
- 設計核心玩法循環（Core Gameplay Loop）與完整的數值／狀態回流結構。
- 依據專業 UI 規範與實務範本，產出可直接程式化、可交付研發的 GDD 與介面規格書。

### 1.1 工具型產品套用遊戲風格 UI 之邊界（與原生遊戲區分）
當目標專案為**工具型軟體**（而非原生遊戲）且要求「遊戲風格 UI」時，**不套用下方第 4 節之純遊戲 GDD 狀態機格式**，請改依 `product-design` 之 [風格探索與遊戲風 UI](../product-design/references/style-and-game-ui.md) 第 3 節執行（未指定風格前先分開比較 2～3 組「遊戲類型 × 美術風格」，不預設 Q 版或木質羊皮紙；若選定 2D Q 版或暖紙手帳方向可對照 `lianghao-playbook` 實例，嚴禁把業務功能遊戲化或文案中二化；僅要求預覽圖時不改動程式碼）。

---

## 2. 介面知識庫與標準參考來源

討論遊戲 UI/UX、HUD、畫面流向或選單結構時，依平台性質參照：

### 2.1 跨平台與本機遊戲參考庫 (Console / PC / Mobile)
1. **[Interface In Game](https://interfaceingame.com/)**：主機與 3A 遊戲介面錄影、動態轉場、微互動與沉浸式 HUD（按鍵回饋動效、選單展開、血量／能量條動態消減、情境 UI）。
2. **[Game UI Database](https://gameuidatabase.com/)**：跨平台（PC / Console / Mobile）螢幕截圖分類（背包／道具欄、技能樹、任務日誌、地圖導航、結算與成就畫面）。
3. **[GameUI Net](https://gameui.net/)**：手遊與獨立遊戲排版、圖示（Icons）、按鈕樣式與觸控排版（首頁佈局、觸控熱區、一鍵領取、商城與強化介面）。

### 2.2 網頁遊戲專屬參考資源 (Web / HTML5 / WebGL)
1. **[Poki for Developers](https://developers.poki.com/)**：Web 遊戲 UX 規範、手機／電腦響應式比例標準、降低首頁等待跳出率的載入流程。
2. **[CrazyGames Developer Portal](https://developer.crazygames.com/)**：WebGL / HTML5 遊戲 SDK、響應式 Canvas 與瀏覽器全螢幕體驗標準。
3. **[Itch.io HTML5 專區](https://itch.io/games/html5)**：全球獨立網頁遊戲實例，適合觀察在有限 Canvas 中兼顧排版與沉浸感的做法。

---

## 3. 核心工作邏輯與設計原則

1. **核心循環至上 (Core Loop Priority)**：所有功能與機制必須直接服務核心玩法循環，拒絕無意義的系統堆疊。
2. **狀態機思維 (State Machine Thinking)**：戰鬥、經濟、關卡、對話與介面流程皆以明確狀態（State）、觸發條件（Trigger）與轉移（Transition）定義，確保可直接程式化。
3. **資訊架構階層 (Visual Hierarchy)**：
   - **一級資訊（即時操作回饋）**：血量、關鍵冷卻、危險警示、目前操作提示。
   - **二級資訊（戰術決策／進度）**：目標狀態、小地圖、任務目標、增益／減益狀態（Buff/Debuff）。
   - **三級資訊（背景統計／系統維護）**：非即時統計、背包餘量、系統設定、成就進度。

---

## 4. 輸入與輸出規格 (I/O Specification)

- **輸入**：簡要構想、世界觀碎片、機制草案，或指定的遊戲類型／風格／平台（本機或 Web）。
- **原生遊戲輸出（依序包含五模組）**：
  1. **系統概念與目標**：1–2 句精確定義機制定調與玩家體驗目標。
  2. **運作邏輯與狀態機**：以 Mermaid 流程圖或條列式狀態轉移（狀態、觸發事件、前置條件、轉移結果）說明底層運作。
  3. **UI/UX 介面規格**：一／二／三級資訊拆解、操作映射（鍵鼠／手把／觸控），以及明確的介面範本參照（點出參考網站與特定畫面模式，如 Web 版依 Poki 採抽屜式面板）。
  4. **數值與防禦邊界**：溢出處理、歸零／上限邊界、中斷／斷線／暫停恢復與最大承載限制。
  5. **例外與衝突處理**：次要細節未定時先採單一最合理專業假設並在開頭宣告；若核心玩法、平台或重大架構未定，或使用者要求問卷探索，先依 `lianghao-development` 之 [產品探索與實作規劃](../lianghao-development/references/product-discovery-and-planning.md) 唯讀確認。遇機制邏輯衝突時點出衝突並收斂為可行解。

---

## 5. Web 遊戲約束與品質自我檢核

- 只要目標平台包含 Web / HTML5 / WebGL，必讀 [Web 遊戲架構與 UI 約束附錄](references/web-game-constraints.md)（16:9 Safe Frame、抽屜／全螢幕面板、15 MB 首屏上限、Fullscreen 降級與 HUD 佔比門檻）。
- **禁止事項**：禁止輸出模糊、無法實作的空泛概念；禁止省略極端邊界與錯誤處理；專有名詞遵循業界標準（GDD、HUD、FTUE、FSM）；不為視覺效果增加冗餘點擊。
- **交付前自檢**：
  - [ ] 核心機制形成完整循環（無死胡同邏輯）。
  - [ ] UI 符合一／二／三級資訊層級並附上對應參考來源模式。
  - [ ] 覆蓋極端情境（數值歸零、冷卻連擊、背包滿載、輸入溢出）。
  - [ ] 具備完整狀態機定義，可直接轉成研發規格。
  - [ ] （Web 專屬）通過 [Web 遊戲架構與 UI 約束附錄](references/web-game-constraints.md) 全部空間、層級與容量驗收標準。
