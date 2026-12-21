# Web 前端、離線 PWA 與公務網站自動化解法庫

本文件整理純前端離線工具、PWA 快取、前端報表、地圖／行動互動、雲端同步與公務網站自動化的已驗證工程處方（括號內為參考專案代號）。桌面／Python／遊戲解法見 [桌面、Python 與遊戲解法庫](solutions-desktop-python-game.md)。

---

## 1. 純前端、離線 `file://` 與 PWA

- **ES Modules 與本機 `fetch` 遭 CORS 阻斷 `[02][04][08][11][13]`**：
  - 需雙擊 `index.html` 直接開啟的鑑識／公務工具，採傳統 `<script>` 並固定載入順序（如 `geometry → parser → app`），所有相依（Tailwind 預編譯 CSS、Leaflet、SheetJS、JSZip、docx、jsPDF、圖示）本機化於 `vendor/`。
  - 拆分前端 JS 模組時同步更新 Tailwind CLI `--content` 掃描清單，避免樣式無聲遺失（`[04]`）。
  - 純靜態 JSON 站由腳本同步內嵌 `FALLBACK` 常數，線上走 `fetch`、本機直開自動降級（`[13]`）；保留 ES Modules 的專案附薄 `RUN.bat` 啟動 `127.0.0.1` 靜態伺服器（`[11]`）。
- **Web Worker 在 `file://` 與隔離內網載入套件失敗 `[08]`**：
  - 建置期直接把本機函式庫（如 `xlsx.bundle.js`）組入 Blob Worker，移除相對路徑與 CDN 備援；自動化測試直接測正式 Worker 組合且禁網。
- **GitHub Pages 同來源多 PWA 互刪快取與選用檔卡死安裝 `[02][11][15][17][18]`**：
  - `sw.js` 定義專案專屬 `CACHE_PREFIX`，`activate` 僅刪同前綴舊快取，並寫成單元回歸測試。
  - 選用設定檔絕不放進 `cache.addAll()`；升版同步更新 SW 快取版號，無 SW 靜態頁注入 `?v=vX.Y.Z-<hash>` 破除舊快取；輕量速查採 Network-First＋離線回退。

---

## 2. 前端報表、大量檔案防凍結與地圖／行動／雲端

- **Word OpenXML 排版失真與字數爆頁 `[04]`**：
  - 僅中繼分隔段用小行高，文字儲存格一律自然行距；全文統一標楷體；正確設定 A4 橫向 twips 與 `<w:br/>` 手動換行；依公務版型實算全形／行數上限（保護中文 IME 組字、不靜默截字），以 **Golden Baseline 測試**鎖定 Word／Excel／PDF 結構。
- **大量圖片／ZIP 造成 OOM 或主執行緒凍結 `[04][08]`**：
  - 圖片用 Object URL 取代 Base64，移除／清空必呼叫 `revokeObjectURL`；大報表匯出採批次 Yield 讓步事件迴圈並回報進度（`[04]`）。
  - ZIP 解壓設 3 層／500 檔／500 MB 上限，累積單檔錯誤不中斷整批；多工作表逐頁讀取；金融歸戶採「銀行＋帳號」雙鍵，未知銀行不跨行套用、戶名衝突不覆蓋（`[08]`）。
- **嚴格 CSP（Tauri）事件委派與燈箱旋轉反向 `[04][18]`**：
  - 零行內 `on*` 屬性；事件委派顯式傳入目標卡片防拖曳抓到容器；`pointerdown` 先查 `Ctrl`/`Shift` 防清空多選；禁止對含事件子節點的容器用 `innerHTML +=`；大圖燈箱採雙層舞台 DOM 解耦 Pan/Zoom 與 Rotation，消除旋轉 90°/270° 後拖曳反向。
- **機關 Chrome GPO 擋下資料夾授權寫入 `[04]`**：
  - File System Access 授權須在耗時壓縮前取得；若遭機關政策（如 `DefaultCookiesSetting = 4`）或使用者取消拒絕，不靜默吞錯，明確白話提示並退回瀏覽器預設下載。
- **Leaflet 螞蟻字、Zoom 空白畫面與密集軌跡毛線團 `[02][21]`**：
  - 標準 256px 圖磚停用 `detectRetina: true`，監聽 `baselayerchange` 動態同步 `map.setMaxZoom()`；抽屜掛 `L.DomEvent.disableScrollPropagation` 並於轉場後 `map.invalidateSize()`；離線或圖磚失效自動備援 NLSC 圖層或紙面座標模式。
  - 時空軌跡採 24H 柱狀圖拖曳＋自動跨午夜歸晚、同點 15s 透明去重、同廊道流向聚合以線寬（2.2–8.5px）表頻次、180m 漏拍收斂、去回程二次貝茲微弧分道、空白備註比對 35m 內監控點補名（`[21]`）。
- **行動裝置高度、iOS 瀏海與跨月日期溢出 `[02][11][17][18]`**：
  - 用 `dvh` 取代 `vh`、`viewport-fit=cover`、`env(safe-area-inset-*)`、`visualViewport` 鍵盤避讓、≥44px 觸控熱區；日期計算禁止先 `setMonth()` 再設日（防 1/31 跳 2 月變 3/3），月底固定扣款貼合當月最後一天並保留原基準日。
- **雲端同步假性成功與離線復活 `[11][17][18]`**：
  - 雲端寫入失敗（如 403）保留表單並明確提示錯誤；Firebase 採版本衝突檢查、持久化離線待同步佇列與刪除標記防復活；公開碼零私人帳號，權限交 Firestore Rules（含 `email_verified == true`）＋模擬器測試；還原備份採「驗證 ➜ 預覽 ➜ 合併」並先自動留存 `before-restore` 副本。

---

## 3. 公務網站自動化與 LLM 協作防呆

- **內網重複點閱優先做零安裝 Bookmarklet `[19 對話]`**：須憑證登入且無分頁的內網列表，優先寫純瀏覽器書籤小工具：手動登入後觸發，等待彈出視窗完成且 `jQuery.active === 0` 才關窗重整，筆數未減少即停止防無窮迴圈。
- **公務平臺動態 DOM 與跨站 SSO 防護 `[07]`**：開發前先以 Chrome CDP 實測真實請求與隱藏連結；設定危險連結黑名單（「簡報／講義／下載」）防誤點離開課程；檢查實際「我的課程狀態」容器避免靜態警語誤判修畢；同源 `fetch` 解決跨分站雜湊衝突；`ERR_TOO_MANY_REDIRECTS` 採 Catch-and-Skip。
- **題庫優先＋LLM 批次作答＋讀回驗證 `[07]`**：多選答案正規化多種分隔符與連寫，勾選後**強制讀回 DOM 實際 `checked` 集合比對**，不一致絕不交卷；Gemini 遇 503 自動降級備援模型鏈並處理棄用參數；雲端回報強制固定傳 `"匿名"`（杜絕回退帳號／身分證）、日誌剝除 URL 查詢參數、JS 採 `arguments[0]` 傳參；介面以「狀態模型＋頂部原地更新卡＋里程碑合併日誌」取代數千行原始 Log。
