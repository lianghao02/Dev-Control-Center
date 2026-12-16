# 跨專案標竿藍圖與技術選型速查

開始新專案、新增跨領域功能或重構既有系統前，先依本表定位最接近的已驗證專案，直接借鑑其目錄切分、部署模式與測試基線。

---

## 1. 按題型快速查表（要做 X ➜ 先參考哪個專案）

| 你現在要做的題型 | 首選標竿專案 | 關鍵可複用模式 |
| :--- | :--- | :--- |
| **手機日常輕工具／離線速查表** | `[15]` + `design-system` | 暖紙手帳 Token、首屏 2×2 卡片＋Bottom Sheet、Network-First `sw.js`、PWA＋單檔 HTML 雙交付 |
| **跨裝置個人／家庭雲端協作 Web App** | `[17]`、`[11]`、`[18]` | Firebase Auth + Firestore Rules 模擬器測試、白名單部署建置、離線待同步佇列＋刪除標記、安全備份預覽合併 |
| **高機敏純瀏覽器資料解析／轉檔（免安裝、可 `file://` 直開）** | `[08]`、`[21]` | 本機 Tailwind＋`vendor/`、建置期組入 Blob Web Worker、ZIP 防炸容錯、民國年／Big5 自動辨識、筆數透明對帳 |
| **地圖空間分析／時空軌跡視覺化** | `[02]`、`[21]` | 零外掛幾何剪裁、底圖 `maxZoom` 連動、24H 柱狀圖拖曳篩選、同廊道流向聚合線寬與貝茲分道、離線備援圖層 |
| **瀏覽器端工作台＋精準生成 Word／Excel／PDF（兼桌面封裝）** | `[04]` | 全站事件委派（0 行內 `on*`）＋嚴格 CSP、Tauri v2 雙軌、OpenXML 精準排版＋Golden Baseline 鎖版、雙層舞台燈箱 |
| **純靜態公開目錄／作品集網站** | `[13]` | `data/projects.json` 單一來源＋腳本同步 `FALLBACK_PROJECTS` 兼顧線上 `fetch` 與 `file:///` 直開 |
| **Windows 秒開原生單檔工具（影像／PDF／Office 轉檔）** | `[03]`、`[09]` | C# `.NET 8` WPF `PublishSingleFile`、STA＋`SemaphoreSlim` Office COM 生命週期、零外部依賴 PDF 向量合成與三段壓縮、IGEF 解密續跑 |
| **Windows 桌面置底／Win32 整合或拆解巨型遺留單體** | `[19]` | 先建特徵化黃金檔測試再拆 `partial class`、三態實體搬移防呆、透明視窗防殘影、9-Slice 不拉伸切片 |
| **公務網站自動化／免安裝 Python Qt 桌面工具** | `[07]` | `Launcher.cs` 無黑窗 EXE＋`python_embed -s`＋`PySide6-Essentials`、`current/` 與 `data/` 分離無痛更新、CDP 實測、填答讀回驗證、Bookmarklet 輕量自動化 |
| **大量監視器／本機影音 AI 批次處理與去識別化** | `[01]`、`[12]` | 零外部 `ffmpeg.exe` 純 PyAV 管線、有理數幀率防音畫漂移、雙軌解碼＋世代標記防 Seek 競爭、高召回後處理合併＋單目標鎖定追蹤 |
| **大型壓縮封存整理＋Colab GPU 雲端 AI 管線** | `[14]` | 階段式（Phase-by-Phase）跨卷配對、低信心日期分流、`.part` 原子落盤、ZIP Bomb 防護、Colab 本地 SSD 分波解壓抗 FUSE 斷線 |
| **教育／策略 HTML5 網頁遊戲與平板單屏 PWA** | `[16]`、`[22]` | 零 DOM 核心引擎＋可重現 PRNG＋千局模擬驗證 Gate、DOM 注音／實體鍵碼與 Canvas 分層、實錄優先＋合成備援雙軌音訊／語音 |
| **多 Repo CLI 中樞與跨機設定同步** | `[00]` | 單一薄 BAT＋PS 5.1/7 雙相容、`git.exe` 單次 `porcelain=v2` 狀態引擎、`-CheckOnly` ➜ `-Execute`、長路徑 ZIP64 冷備份 |

---

## 2. 全生態系 21 專案實戰藍圖總表

| 代號 | 專案名稱 | 定位 | 核心技術棧與交付型態 | 代表性架構亮點 |
| :--- | :--- | :--- | :--- | :--- |
| **`[00]`** | `00_Dev-Control-Center` | 跨專案 AI 規範總部、Git 安全同步與跨機設定中樞 | 薄 BAT + PS 5.1/7 + Python 契約檢核與長路徑 ZIP64 | 單次 `git.exe` 掃描（161s→40s）；`-CheckOnly` 預檢部署；AGY 脫敏範本＋本機包搬家；Skill 契約自動檢查 |
| **`[01]`** | `01_AG-MONITOR-Smart-Video-Screening` | 大量監視器裸流 AI 快篩與全景截圖工作站 | Python 3.13 + PyAV + OpenCV + YOLO + Eel；`python_embed` CPU 可攜包 | 零拷貝裸流解碼（`.h265`/`.dav`）；空景 Time-Jump；絕對位移抗抖動與機車騎士融合；Headless 模式＋有界 Writer Queue |
| **`[02]`** | `02_Cell-Tower-Map-Locator` | 基地台調閱定位與訊號扇形空間交集分析 | 純 HTML/JS（固定序 `<script>`）+ 本機 Tailwind + Leaflet + PWA | 零外掛 Sutherland-Hodgman 交集熱區；`baselayerchange` 動態同步 `maxZoom`；手機 Bottom Sheet＋手勢隔離；零個資 URL Hash |
| **`[03]`** | `03_Police-Image-Toolkit` | 警務手機圖片轉檔與螢幕錄影逐段截圖工具 | C# / `.NET 8` WPF（MVVM），`PublishSingleFile` 單檔（~69 MB） | `MediaPlayer`＋`DrawVideo` 原生解析度截圖；「目前畫面｜上張對照」並排工作台；EXIF/ICC 保留與 AutoOrient；`.pit-recovery` 回收區 |
| **`[04]`** | `04_Photo-Report-Generator` | 現場照片清冊套印工作台（取代 Excel VBA） | 純 HTML/JS + 本機 Tailwind/`docx`/`jsPDF`/`xlsx` + IndexedDB + Tauri v2 雙軌 | 0 行內 `on*`＋嚴格 CSP；OpenXML 三公務版型＋Golden Baseline 鎖版；雙層舞台燈箱；Object URL 控管＋批次 Yield；`.prp` 去重合併 |
| **`[07]`** | `07_auto-learning-bot` | 公務數位研習平臺輔助與人機協同測驗工作台 | `Launcher.cs` + `python_embed` + `PySide6-Essentials` + Selenium + SQLite | 雙平臺隔離共用答題政策；狀態模型＋冒險日誌取代 4000 行原始 Log；`current/` 與 `data/` 分離更新；題庫優先＋Gemini 503 備援＋讀回驗證 |
| **`[08]`** | `08_Financial-Data-Parser` | 銀行交易 CSV / XLSX / ZIP 鑑識轉檔工具 | 純 HTML/JS + 本機 Tailwind + Blob Web Worker（內嵌 SheetJS）+ JSZip | 建置期將 SheetJS 組入 Blob Worker 支援完全離線；ZIP 3 層/500 檔/500 MB 防炸；UTF-8/Big5/UTF-16 辨識；銀行＋帳號雙鍵智慧歸戶 |
| **`[09]`** | `09_PaperSwitch` | 2D 文具工坊風多格式文件轉檔、排版與 PDF 壓縮 | C# 12 / `.NET 8` WPF + `PdfSharp` + WinRT PDF + Office COM + xUnit | 零外部依賴三段式 PDF 壓縮（保護透明遮罩、不越壓越大）；STA＋`SemaphoreSlim` COM 防孤兒進程；IGEF 加密解密續跑；長邊上限縮圖快取 |
| **`[11]`** | `11_Calendar-Card-App` | 家庭共用卡片式行事曆 | 純 HTML/CSS/ES Modules + Firebase Auth/Firestore + PWA（相容舊 GAS） | 規則式自然語言智慧輸入；本機 vs 雲端同步狀態透明區分；`prepare-pages.mjs` 注入公開設定；Firestore Rules 模擬器驗證 |
| **`[12]`** | `12_ClipMask-AI` | 100% 離線影音去識別化、AI 人臉追蹤與目標容量壓縮 | Python + PySide6 + PyAV + OpenCV YuNet ONNX；PyInstaller Portable ZIP | 零外部 `ffmpeg.exe` 四路徑匯出；有理數 `fps_fraction` 防音畫漂移；雙軌解碼＋世代標記防 Seek 跳動；單目標鎖定追蹤＋純聲學 VAD |
| **`[13]`** | `13_Project-Hub` | 公開作品集展示入口站 | 純 HTML/CSS/JS（零建置，GitHub Pages）+ Python 同步腳本 | `data/projects.json` 同步至 `FALLBACK_PROJECTS` 支援 `file:///` 直開；即時搜尋與技術標籤篩選；跨專案線上版本核對 |
| **`[14]`** | `14_Google-Photos-Takeout-Organizer` | Google Takeout 多分卷安全歸檔＋Colab AI 相簿工作台 | 本機 Python + PySide6（`RUN.bat` + `.venv`）；雲端 Colab（CLIP/GFPGAN/人臉） | 全域階段式跨卷 Sidecar 配對；五層日期仲裁＋低信心分流；Live Photo/RAW 成對綁定；`.gpto-part` 原子落盤；Colab 本地 SSD 分波抗斷線 |
| **`[15]`** | `15_Daily-Drink-Calculator` | 手機單手無加糖冰飲離線配比速查與防溢校核 | 零依賴純 HTML/CSS/JS + PWA（Network-First）+ `build-standalone.mjs` 單檔版 | 對齊 `mobile-series` 暖紙手帳系；首屏 2×2 卡＋Bottom Sheet＋底部 3 頁；條件式進階展開；核心公式全純函式化 |
| **`[16]`** | `16_Wuxia-Typing-Legend` | 臺灣國小新國風水墨注音／英打闖關網頁遊戲 | 純 HTML5/JS + 原生 Canvas 2D + Node 測試（99 項）+ GitHub Pages | DOM `<ruby>` 注音＋實體鍵碼 `event.code` 與 Canvas 四層分離；兒童防挫折（不扣血、免 Backspace）；學年與境界分離；實錄＋合成雙軌音訊 |
| **`[17]`** | `17_Subscription-Manager` | 個人訂閱與固定支出跨裝置管理工具 | 純 HTML/CSS/JS + Firebase（僅 `esbuild` 打包 SDK）+ PWA + Rules 測試 | 白名單 `build:hosting` 隔離私密檔；`domain.js` 純計算（月底／閏年／多幣別分計）；備份預覽合併＋`before-restore` 自動留底；iOS Safe Area |
| **`[18]`** | `18_AromaCraft-Studio` | 手作精油配方調配、成本試算與整瓶庫存管理 | 純 HTML/CSS/JS + Firebase/GAS 雙軌 + `build-standalone.cjs` 單檔建置 | 前後端共用 `Core.html` 後端強制重算；三步驟精靈＋同列填量；價格／配方／成本快照不可變；離線待同步佇列＋官網價格異動防呆閾值 |
| **`[19]`** | `19_DesktopFramesPlus` | 獨立維護台灣繁中桌面實體收納面板與便箋工具 | C# / `.NET 8` WPF + WinForms + Win32 P/Invoke + COM（MSBuild 建置） | 10,900 行巨型單體補 65 項特徵化測試後拆 18 個 `partial class`；實體三態搬移防呆；九宮格切片不拉伸；非同步啟動捷徑（UI 凍結→2–15ms） |
| **`[21]`** | `21_LPR-Track-Analyzer` | 純前端離線車牌辨識時空軌跡與伴隨車組分析 | 純靜態 Web（Vanilla JS + `vendor/` Leaflet/SheetJS），雙擊直開 | 24H 柱狀圖拖曳＋自動跨午夜歸晚；15s 連拍透明去重；同廊道流向線寬聚合＋180m 收斂＋貝茲分道；35m 空白路口補名與伴隨車偵測 |
| **`[22]`** | `22_kid-stock-monopoly` | 親子 Q 版白話新聞股市模擬離線 PWA 遊戲 | Vite + TypeScript + Vitest + `vite-plugin-pwa` + 純內嵌 SVG/CSS 動畫 | 零 DOM 核心＋Mulberry32 純 PRNG＋1,000 局模擬 Gate；8 狀態 FSM 原子落盤＋殘局無損遷移；iPad 4:3 單屏零捲動；雙層音訊與雙層語音 |
| **`[23]`** | `23_Local-Keep-Notes` | 本機便箋手帳（文字／圖片離線紀錄＋Telegram 轉傳） | 純靜態 Web（HTML/CSS/JS）+ 本機目錄儲存／IndexedDB + GitHub Pages PWA | 卡片式便箋＋桌機動態分割檢視；5 秒刪除復原＋垃圾桶；本機設定檔（`tg-settings.local.json`）隔離不入雲端；獨立視窗安裝模式 |
| **`[DS]`** | `design-system` | 跨手機工具共用視覺語言與 Token 單一來源 | W3C DTCG JSON + `mobile-series.tokens.css` + `validate-tokens.mjs` | 統一 `11`/`15`/`17`/`18` 暖紙手帳視覺，透過 `[data-series-app]` 分離主色並自動檢核跨專案漂移與 WCAG 對比 |
