# Web 遊戲專用架構與 UI 約束附錄 (Web Game Constraints)

針對 Web / HTML5 / WebGL 瀏覽器環境，因畫布空間受限且裝置比例破碎，設計與驗收時必須執行以下約束：

---

## 1. 視窗空間與佈局架構 (Viewport & Spatial Strategy)

- **畫布比例標準**：
  - 核心邏輯安全區固定採用 **16:9**（基準解析度 `1920×1080` 或輕量版 `1280×720`）。
  - UI 系統必須實作 **Safe Frame 9 宮格錨點機制**（Top-Left、Top-Right、Bottom-Center 等），支援 letterbox（黑邊補償）或 dynamic bleed（背景延伸填滿），避免瀏覽器網址列或捲軸裁切互動元件。
- **UI 空間節流原則**：
  - **禁忌**：禁止本機遊戲常見的「常駐多欄並列排版」（如左側裝備、中間數值、右側大背包同時常駐）。
  - **解法**：全面改用「單一全螢幕模態對話框（Modal）」或「邊緣抽屜式滑出面板（Drawer Menu）」。
  - **情境浮動 HUD**：非戰鬥狀態隱藏數值條；僅在點擊或狀態變動時以 Toast 或動態浮動文字（Floating Text）呈現。

---

## 2. 互動與跨裝置容錯 (Interaction & Responsive Rules)

- **雙模操作映射 (Hybrid Input)**：支援行動裝置時，UI 點擊熱區（Hitbox）不可小於 **44×44 CSS 像素**，避免手機誤觸，同時保留 PC 滑鼠 Hover 回饋；若專案 `AGENTS.md` 明確定位為純桌機鍵盤遊戲並排除手機／平板，以專案邊界為準，不強制觸控重排。
- **全螢幕降級策略 (Fullscreen Fallback)**：
  - 預設提供一鍵切換 Fullscreen API 按鈕。
  - 偵測到 iOS Safari 或不支援強制全螢幕的環境時，自動切換為「純視窗最大化（Windowed Fullscreen）」排版，並鎖定頁面防止雙擊縮放（Pinch-to-zoom）與下拉重新整理（Pull-to-refresh）。

---

## 3. 素材容量與載入管線 (Asset Budget & Loading Pipeline)

- **初始首屏容量限制**：初次可玩封裝包（First Playable Build）體積控制在 **15 MB 以內**，目標啟動時間小於 3 秒。
- **UI 渲染降規**：
  - 圖示與邊框優先採用 Nine-Patch（九宮格縮放圖片）或向量 SVG／CSS 繪製，避免為不同尺寸切出多張全尺寸背景圖。
  - 動畫優先採用輕量骨骼動畫（如 Spine 輕量模式）或純程式碼補間動畫（Tween），避免大尺寸序列影格動畫。

---

## 4. 網頁遊戲驗收標準 (Web Acceptance Criteria)

- [ ] **空間佔用率**：在 `1366×768`（常見筆電解析度）與手機橫向螢幕下，核心操作 HUD 佔畫面比例 ≤ **20%**。
- [ ] **層級深度**：任何次級選單（設定、商城、背包）進入深度 ≤ **2 層**，且隨時具備明顯的關閉鈕或遮罩點擊關閉區。
- [ ] **安全區防裁切**：具備 Safe Frame 9 宮格錨點，網址列與捲軸不遮擋操作按鈕。
- [ ] **容量與降級**：首屏封裝 ≤ **15 MB**，具備 Fullscreen 降級；支援行動端時熱區 ≥ **44×44 CSS 像素**。
