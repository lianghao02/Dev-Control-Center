# 跨專案高頻問題與已驗證解法庫

本文件整理自 20 個專案實戰中反覆遭遇的真實技術與現場問題，每條均為實際驗證有效的工程處方（括號內為參考專案代號）。

---

## 1. 純前端、離線 `file://`、PWA 與前端報表

### 1.1 `file://` 雙擊直開與完全離線執行
- **ES Modules 與本地 `fetch` 遭 CORS 阻斷 `[02][04][08][11][13]`**：
  - 需雙擊 `index.html` 直接開啟的鑑識／公務工具，採傳統 `<script>` 並固定載入順序（如 `geometry → parser → app`），全數依賴（Tailwind 預編譯 CSS、Leaflet、SheetJS、JSZip、docx、jsPDF、圖示）本機化於 `vendor/`。
  - 拆分前端 JS 模組時，同步更新 Tailwind CLI `--content` 掃描清單，避免樣式無聲遺失（`[04]`）。
  - 純靜態 JSON 資料站由維護腳本同步內嵌 `FALLBACK` 常數，線上走 `fetch`、本機直開自動降級（`[13]`）。
  - 保留 ES Modules 的專案一律附薄 `RUN.bat` 啟動 `127.0.0.1` 靜態伺服器（`[11]`）。
- **Web Worker 在 `file://` 與隔離內網載入套件失敗 `[08]`**：
  - 建置期直接將本機函式庫（如 `xlsx.bundle.js`）組入 Blob Worker，移除相對路徑與 CDN 備援；自動化測試直接測正式 Worker 組合且禁網。
- **GitHub Pages 同來源多 PWA 互刪快取與選用檔卡死安裝 `[02][11][15][17][18]`**：
  - `sw.js` 定義專案專屬 `CACHE_PREFIX`，`activate` 僅刪同前綴舊快取，並寫成單元回歸測試。
  - 選用設定檔絕不放進 `cache.addAll()`；升版腳本同步更新 SW 快取版號，無 SW 的靜態頁注入 `?v=vX.Y.Z-<hash>` 破除瀏覽器舊快取；輕量速查工具採 Network-First＋離線回退。

### 1.2 前端報表、大量檔案防凍結與地圖／行動互動
- **Word OpenXML 排版失真與字數爆頁 `[04]`**：
  - 僅中繼分隔段用小行高，文字儲存格一律自然行距；全文統一標楷體；正確設定 A4 橫向 twips 與 `<w:br/>` 手動換行；依各公務版型實算儲存格全形／行數上限（保護中文 IME 組字、不靜默截字），並以 **Golden Baseline 測試**鎖定 Word／Excel／PDF 結構。
- **大量圖片／ZIP 造成 OOM 或主執行緒凍結 `[04][08]`**：
  - 圖片一律用 Object URL 取代 Base64，移除／清空必呼叫 `revokeObjectURL`；大報表匯出採批次 Yield 讓步事件迴圈並回報進度（`[04]`）。
  - ZIP 解壓設 3 層／500 檔／500 MB 上限並累積單檔錯誤不中斷整批；多工作表全表逐頁讀取；金融歸戶採「銀行＋帳號」雙鍵，未知銀行不跨行套用、戶名衝突不覆蓋（`[08]`）。
- **嚴格 CSP（Tauri）事件委派與燈箱旋轉反向 `[04][18]`**：
  - 零行內 `on*` 屬性，事件委派必顯式傳入目標卡片元素防拖曳抓到容器；`pointerdown` 先檢查 `Ctrl`/`Shift` 防清空多選；禁止對含事件子節點的容器用 `innerHTML +=`；大圖燈箱用雙層舞台 DOM 解耦 Pan/Zoom 與 Rotation，消除旋轉 90°/270° 後拖曳反向。
- **機關 Chrome GPO 擋下資料夾授權寫入 `[04]`**：
  - File System Access 授權必須在耗時壓縮前取得；若遭機關政策（如 `DefaultCookiesSetting = 4`）或使用者取消拒絕，絕不靜默吞錯，明確白話提示並優雅退回瀏覽器預設下載。
- **Leaflet 螞蟻字、Zoom 白屏與密集軌跡毛線團 `[02][21]`**：
  - 標準 256px 圖磚停用 `detectRetina: true`，監聽 `baselayerchange` 動態同步 `map.setMaxZoom()`；抽屜掛 `L.DomEvent.disableScrollPropagation` 並於轉場後 `map.invalidateSize()`；離線或圖磚失效自動備援 NLSC 圖層或紙面座標模式。
  - 時空軌跡採 24H 柱狀圖拖曳＋自動跨午夜歸晚、同點 15s 透明去重、同廊道流向聚合以線寬（2.2–8.5px）表頻次、180m 漏拍收斂、去回程二次貝茲微弧分道、空白備註比對 35m 內監控點補名（`[21]`）。
- **行動裝置高度、iOS 瀏海與跨月日期溢出 `[02][11][17][18]`**：
  - 用 `dvh` 取代 `vh`、`viewport-fit=cover`、`env(safe-area-inset-*)`、`visualViewport` 鍵盤避讓、≥44px 觸控熱區；日期計算禁止先 `setMonth()` 再設日（防 1/31 跳 2 月變 3/3），月底固定扣款貼合當月最後一天但保留原基準日。
- **雲端同步假性成功與離線復活 `[11][17][18]`**：
  - 雲端寫入失敗（如 403）保留表單並明確報錯；Firebase 採版本衝突檢查、持久化離線待同步佇列與刪除標記防復活；公開碼零私人帳號，權限交由 Firestore Rules（含 `email_verified == true`）＋模擬器測試；還原備份採「驗證 ➜ 預覽 ➜ 合併」並先自動留存 `before-restore` 副本。

---

## 2. Windows 桌面、.NET/WPF、Office COM、PDF 與更新防禦

- **Office COM 孤兒進程、誤關使用者簡報與企業加密（IGEF） `[09]`**：
  - COM 呼叫限定專屬 STA 執行緒＋`SemaphoreSlim`；PowerPoint 唯讀開啟（`ReadOnly: -1`）並偵測既有進程與簡報數，僅自開實例且無他檔時才 `Quit()`；單分頁 Excel 採唯一檔名；於獨立 Core 方法逐層 `Marshal.FinalReleaseComObject` 後才 `GC.Collect()`＋`WaitForPendingFinalizers()`。
  - 面對公務機 GoPatrol／IGEF 加密鎖定轉出之 PDF，實作鎖檔偵測與引導解密後續跑流程。
- **零外部依賴三段式 PDF 壓縮黑底／反相／越壓越大與長條頁 OOM `[09]`**：
  - 輕度模式最佳化串流並重壓無遮罩大圖，**略過 `/SMask`、`/Mask`、`/ImageMask`、`/Decode` 與 `/DecodeParms`** 防透明黑底與掃描件反相；中高度改以 WinRT `Windows.Data.Pdf` 依視覺旋轉／裁切重繪 JPEG。
  - 全模式走暫存檔原子替換並加「壓後 ≥ 原檔則保留較小版」防呆；縮圖快取採「長邊上限」等比算圖、同份 PDF 批次開檔並與燈箱快取池分離防 OOM。
- **WPF 透明視窗縮放殘影、原生影片截圖失真與跨執行緒鎖檔 `[03][19]`**：
  - `AllowsTransparency` 視窗內容底板設 100% 不透明＋全面開 `ClipToBounds` 根除縮小殘影（`[19]`）。
  - 影片截圖改以 `MediaPlayer`＋`VideoDrawing`＋`DrawingVisual.DrawVideo` 按 `NaturalVideoWidth × NaturalVideoHeight` 原生擷取，搭配 `MediaOpened` 閘門防黑屏；縮圖採 `BitmapCacheOption.OnLoad` 並 `.Freeze()` 後交背景執行緒，開 `FileShare.ReadWrite | FileShare.Delete`＋`CancellationTokenSource` 防清空鎖檔；JPG 轉檔保留 ICC/EXIF 且 AutoOrient 後歸正 `Orientation = 1`（`[03]`）。
  - 快捷鍵 `PreviewKeyDown` 處理長按連發節流並對緩衝期熱鍵設 `e.Handled = true`，防止事件漏給有焦點的相鄰按鈕（`[03]`）。
- **防毒短鎖「假升級」、中文／`%` 路徑與自毀驅動 `[07][09]`**：
  - 程式目錄（`current/` 或單檔 EXE）與使用者資料（`data/`、`Profiles/`）嚴格分離。
  - 更新批次檔必加 `chcp 65001 >nul`、`%` 轉 `%%`、精確 PID 等待結束、`move /Y` 5 次重試＋`errorlevel` 驗證＋失敗回滾 `.bak`（替換未成絕不寫新 `version.txt`）；聯網更新加官方網域白名單、安裝前二次 SHA-256、解壓總位元組上限與精確檔案清冊比對；WebDriver 採「下載驗證完整再原子替換」防斷網自毀舊版。
- **實體檔案三態搬移、開機自啟驗證與巨型 Win32 類別安全拆檔 `[19]`**：
  - 檔案搬移檢查 `Exists(src)` 與 `Exists(dst)` **三態**（完成／未移／雙存在半套），同框誤拖 No-op 防 `(1)` 副本，拆框退回桌面遇同名序號避讓且部分失敗保留現場。
  - 開機自啟寫入 `Run` 機碼後讀回驗證路徑與 `StartupApproved\Run` 狀態；捷徑啟動改 `Task.Run` 非同步，UI 凍結從數秒降至 2–15ms。
  - 拆萬行級 Win32/WPF 單體：先打還原 Tag → 補特徵化與結構黃金檔測試 → 拆成 `partial class` 且各檔複製逐字相同 `using` 區塊防 `dynamic` 漂移 → 拆後「故意改壞抽查」確認測試網有效。
- **PowerShell 原生指令誤殺、Git 掃描提速與 260 字元長路徑打包 `[00][07]`**：
  - 封裝原生 CLI（如 `git.exe`）暫切 `$ErrorActionPreference = 'Continue'` 改驗 `$LASTEXITCODE`；多 Repo 狀態掃描改直呼 `git.exe status --porcelain=v2 --branch`（實測 14 專案 161s → 40s）。
  - 超大或深路徑備份採 Python 長路徑前綴＋ZIP64，備份前偵測主程式執行中即阻擋以保 SQLite `-wal`；Python 可攜包改 `PySide6-Essentials`、剔除 QML／`.obj`、內嵌 `MSVCP140*.dll` 至 `runtime/` 根目錄並以 `Launcher.cs` 呼叫 `python_embed\python.exe -s`。

---

## 3. 公務網站自動化與 LLM 協作防呆

- **內網重複點閱優先做零安裝 Bookmarklet `[19 對話]`**：須憑證登入且無分頁的內網列表，優先寫純瀏覽器書籤小工具：手動登入後觸發，等待彈窗完成且 `jQuery.active === 0` 才關窗重整，筆數未減少自動停止防死循環。
- **公務平臺動態 DOM 與跨站 SSO 防護 `[07]`**：開發前先以 Chrome CDP 實測真實請求與隱藏連結；設定危險連結黑名單（「簡報／講義／下載」）防誤點離開課程；檢查實際「我的課程狀態」容器避免靜態警語誤判修畢；同源 `fetch` 解決跨分站雜湊衝突；`ERR_TOO_MANY_REDIRECTS` 採 Catch-and-Skip。
- **題庫優先＋LLM 批次作答＋讀回驗證 `[07]`**：多選答案正規化多種分隔符與連寫，勾選後**強制讀回 DOM 實際 `checked` 集合比對**，不一致絕不交卷；Gemini 遇 503 自動降級備援模型鏈並處理棄用參數；雲端回報強制固定傳 `"匿名"`（杜絕回退帳號／身分證）、日誌剝除 URL 查詢參數、JS 採 `arguments[0]` 傳參；介面以「狀態模型＋頂部原地更新卡＋里程碑合併日誌」取代數千行原始 Log。

---

## 4. Python、PyAV 影音、AI 視覺與大型封存批次

- **零外部 `ffmpeg.exe` 依賴的純 PyAV 四路徑引擎與防漂移 `[01][12]`**：
  - 解碼（含 `.h265`/`.dav` 監控裸流）、封包級無損剪輯、精確重編碼與目標容量壓縮統一走 PyAV；捕捉 `InvalidDataError` 單片隔離不拖垮整批。
  - 保留精確有理數幀率（`fps_fraction`）依來源時間換算 PTS（29.97 fps 漂移 53ms → <5ms）；對異常容器 FPS（如 WMV `base_rate=1000`）設上下限並正規化非標準音訊 channel layout。
- **雙軌解耦、世代標記防 Seek 跳動與有界 Writer Queue `[01][12]`**：
  - 主播放、懸浮縮圖、AI 推論、影像存檔彼此解耦不搶解碼鎖；Seek 引入 `_seek_generation` 世代號先停舊播放並丟棄舊世代訊號；UI 取消穿透長迴圈 `should_cancel` 回呼；批次寫檔走有界佇列，區分正常停止（排空寫完）與強制中斷。
  - `multiprocessing.Manager()` 子程序正常收尾時，狀態同步執行緒捕捉 `BrokenPipeError`/`EOFError`/`OSError` 平順退出。
- **AI 偵測碎片化與 Human-in-the-Loop 安全鏈 `[01][12]`**：
  - 維持偵測高召回不降靈敏度，透過後處理 `merge_adjacent_tracks`（時間不重疊＋間隔與距離門檻）自動合併碎片，並提供「單一目標鎖定追蹤」避免路人軌道；監視器以絕對位移判定抗抖動＋機車騎士融合框合併同波截圖。
  - 遮罩座標一律存未外擴原始值、僅渲染時套用上限外擴並四邊獨立裁切；人工關鍵影格優先不被自動覆寫；任何修改強制重設 `reviewed = False`；覆蓋檢查改全軌跡聯集提醒（預設取消、由人確認）而非單軌硬擋。
- **多封存分卷階段式配對、日期信心仲裁與 Colab 抗 FUSE 斷線 `[14]`**：
  - 跨卷 Sidecar 比對採「全域階段式（Phase-by-Phase）」：全檔案跑完高優先精確配對才進字首回退，防低優先搶佔；僅靠上傳時間／`mtime` 者送 `Review/Low-Confidence-Date/`；自動修復 CP437/Big5 亂碼、攔截 1000:1 ZIP Bomb 與 Symlink、成對媒體（Live Photo／RAW+JPEG）衝突聯動遞增序號、寫入採 `.part` 同目錄原子改名。
  - Colab 處理 Google Drive 大型壓縮檔一律先分波複製至本地 SSD 解壓＋目錄存在即略過續跑＋16 執行緒 EXIF＋FUSE 自癒重試，避免掛載點隨機 I/O 觸發 `Errno 107`。
- **PyInstaller Qt 打包與系統暫存隔離 `[03][12]`**：
  - PyInstaller 打包明確鎖定 DLL 搜尋路徑，防止混入系統 PATH 他版 ICU DLL 致 Qt 崩潰；必於「含中文空白路徑＋清空 Python 環境變數」實測啟停。
  - `.lock`、診斷 log、UI 偏好全存 `%LOCALAPPDATA%\<AppName>\`，輸出目錄只留成品與無絕對路徑／無個資之索引檔。

---

## 5. 遊戲引擎、輸入法相容與雙軌音訊／語音

- **零 DOM 核心引擎＋千局統計模擬驗證 Gate `[16][22]`**：
  - 核心規則層禁止接觸 DOM 與 `Math.random()`，全採可重現純值 PRNG（如 Mulberry32）＋獨立文案雜湊去重；凡涉及經濟、掉落或策略改動，交付必跑數百至千局無頭模擬驗證策略分化與零負數邊界。
  - 凡消耗 RNG 或結束回合先算完、原子寫入 `localStorage`（含 checksum 與版本無損遷移）再播動畫，防止重整作弊或殘局損毀。
- **臺灣大千注音與系統 IME 隔離 `[16]`**：
  - 題目文字採 DOM 原生 `<ruby>` 與高辨識黑／宋體（禁書法體）；鍵盤判定放於純事件層，以實體鍵碼 `event.code` 映射並正確處理微軟注音 `composition` 事件，絕不塞進 Canvas。
- **實錄優先＋內建合成無縫降級雙軌音訊／語音 `[16][22]`**：
  - 音樂與音效優先載入實錄 MP3／OGG，載入失敗或離線無檔自動降級 WebAudio 合成音；語音播報優先預錄 MP3，無檔自動降級瀏覽器 `zh-TW` TTS，兼顧質感與零靜默故障。
