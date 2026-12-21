# 跨專案標竿藍圖與技術選型速查

開始新專案、新增跨領域功能或重構既有系統前，先依本表定位最接近的已驗證專案，借鑑其目錄切分、部署模式與測試基線。

---

## 1. 按題型速查（要做 X ➜ 先參考哪個專案）

| 題型 | 首選標竿 | 關鍵可複用模式 |
|:---|:---|:---|
| **手機日常輕工具／離線速查** | `[15]` + `design-system` | 暖紙手帳 Token、首屏 2×2 卡＋Bottom Sheet、Network-First `sw.js`、PWA＋單檔 HTML |
| **跨裝置個人／家庭雲端 Web App** | `[17]`、`[11]`、`[18]` | Firebase Auth + Firestore Rules 模擬器、白名單建置、離線待同步佇列＋刪除標記、安全備份預覽合併 |
| **高機敏純前端資料解析（可 `file://` 直開）** | `[08]`、`[21]` | 本機 Tailwind＋`vendor/`、建置期組入 Blob Worker、ZIP 防炸容錯、民國年／Big5 辨識、筆數對帳 |
| **地圖空間／時空軌跡分析** | `[02]`、`[21]` | 零外掛幾何剪裁、底圖 `maxZoom` 連動、24H 柱狀圖篩選、同廊道流向線寬與貝茲分道、離線備援圖層 |
| **瀏覽器工作台＋Word／Excel／PDF（兼桌面）** | `[04]` | 全站事件委派（0 行內 `on*`）＋嚴格 CSP、Tauri v2 雙軌、OpenXML＋Golden Baseline、雙層舞台燈箱 |
| **純靜態公開作品集站** | `[13]` | `data/projects.json` 單一來源＋腳本同步 `FALLBACK_PROJECTS` 兼顧線上 `fetch` 與 `file:///` |
| **Windows 原生單檔工具（影像／PDF／Office）** | `[03]`、`[09]` | C# `.NET 8` WPF `PublishSingleFile`、STA＋`SemaphoreSlim` COM、無損／三段 PDF 壓縮、IGEF 解密續跑 |
| **桌面置底／Win32 整合或拆解巨型單體** | `[19]` | 特徵化黃金檔測試再拆 `partial class`、三態實體搬移防呆、透明視窗防殘影、九宮格切片 |
| **公務網站自動化／免安裝 Python Qt** | `[07]` | `Launcher.cs`＋`python_embed -s`＋`PySide6-Essentials`、`current/` 與 `data/` 分離、CDP 實測、填答讀回、Bookmarklet |
| **大量監視器／影音 AI 批次與去識別化** | `[01]`、`[12]` | 零外部 `ffmpeg.exe` 純 PyAV、有理數幀率防漂移、雙軌解碼＋世代標記防 Seek 競爭、單目標鎖定追蹤 |
| **大型壓縮封存整理＋Colab GPU 管線** | `[14]` | 階段式跨卷配對、低信心日期分流、`.part` 原子寫入、ZIP Bomb 防護、Colab 本機 SSD 分波抗 FUSE 斷線 |
| **教育／策略 HTML5 網頁遊戲與平板 PWA** | `[16]`、`[22]` | 零 DOM 核心＋可重現 PRNG＋千局模擬 Gate、DOM 注音／實體鍵碼與 Canvas 分層、雙軌音訊／語音 |
| **多 Repo CLI 中樞與跨機設定同步** | `[00]` | 單一薄 BAT＋PS 5.1/7、`git.exe porcelain=v2` 掃描、`-CheckOnly` ➜ `-Execute`、長路徑 ZIP64 備份 |

---

## 2. 全生態系 21 專案藍圖總表

| 代號 | 專案名稱 | 定位 | 技術棧與交付 | 核心架構亮點 |
|:---|:---|:---|:---|:---|
| **`[00]`** | `00_Dev-Control-Center` | AI 規範總部與跨機中樞 | 薄 BAT + PS 5.1/7 + Python + Node Hook | `git.exe` 掃描；`-CheckOnly` 預檢；AGY 去識別化搬家；Skill 契約與 BOM 檢核 |
| **`[01]`** | `01_AG-MONITOR-Smart-Video-Screening` | 監視器裸流 AI 快篩 | Python + PyAV + OpenCV + YOLO + Eel | 零拷貝 `.h265`/`.dav`；空景跳躍；絕對位移抗抖動＋騎士融合；有界寫檔佇列 |
| **`[02]`** | `02_Cell-Tower-Map-Locator` | 基地台扇形交集定位 | 純 HTML/JS + 本機 Tailwind + Leaflet + PWA | 零外掛交集熱區；`maxZoom` 連動；手機 Bottom Sheet；零個資 URL Hash |
| **`[03]`** | `03_Police-Image-Toolkit` | 警務圖片轉檔與錄影截圖 | C# `.NET 8` WPF，`PublishSingleFile` | `DrawVideo` 原生截圖；並排對照工作台；EXIF/ICC＋AutoOrient；回收區 |
| **`[04]`** | `04_Photo-Report-Generator` | 現場照片清冊套印台 | 純 HTML/JS + 本機套件 + Tauri v2 | 0 行內 `on*`＋CSP；OpenXML＋Golden Baseline；雙層燈箱；Object URL 控管 |
| **`[07]`** | `07_auto-learning-bot` | 公務研習人機測驗台 | `Launcher.cs` + `python_embed` + PySide6 | 雙平臺共用政策；狀態模型取代長 Log；`current/` 與 `data/` 分離；503 備援＋讀回 |
| **`[08]`** | `08_Financial-Data-Parser` | 銀行交易 CSV/XLSX/ZIP 轉檔 | 純 HTML/JS + 本機 Tailwind + Blob Worker | 建置期組入 SheetJS 全離線；ZIP 防炸；Big5 辨識；銀行＋帳號雙鍵歸戶 |
| **`[09]`** | `09_PaperSwitch` | 2D 工坊文件轉檔與 PDF 壓縮 | C# `.NET 8` WPF + `PdfSharp` + WinRT + COM | 三段 PDF 壓縮（護透明遮罩）；STA＋`SemaphoreSlim` 防孤兒處理程序；IGEF 續跑 |
| **`[11]`** | `11_Calendar-Card-App` | 家庭共用卡片行事曆 | 純 HTML/ES Modules + Firebase + PWA | 自然語言輸入；本機／雲端狀態透明；`prepare-pages.mjs`；Rules 模擬器測試 |
| **`[12]`** | `12_ClipMask-AI` | 離線影音去識別與壓縮 | Python + PySide6 + PyAV + YuNet ONNX | 純 PyAV 四路徑匯出；有理數幀率防漂移；雙軌解碼＋世代標記；純聲學 VAD |
| **`[13]`** | `13_Project-Hub` | 公開作品集展示站 | 純 HTML/CSS/JS + Python 同步 | `data/projects.json` 同步 `FALLBACK_PROJECTS` 支援 `file:///`；版本核對 |
| **`[14]`** | `14_Google-Photos-Takeout-Organizer` | Takeout 歸檔＋Colab AI | PySide6（`RUN.bat` + `.venv`）+ Colab | 階段式跨卷配對；五層日期仲裁；成對綁定；`.gpto-part` 原子寫入；SSD 分波 |
| **`[15]`** | `15_Daily-Drink-Calculator` | 手機無加糖冰飲速查 | 零依賴 HTML/CSS/JS + PWA + 單檔版 | `mobile-series` 暖紙手帳；首屏 2×2 卡＋Bottom Sheet；純函式公式 |
| **`[16]`** | `16_Wuxia-Typing-Legend` | 國小水墨注音／英打遊戲 | 純 HTML5/JS + Canvas 2D + Node 測試 | DOM `<ruby>`＋`event.code` 與 Canvas 分層；防挫折機制；雙軌音訊 |
| **`[17]`** | `17_Subscription-Manager` | 個人訂閱固定支出管理 | 純 HTML/CSS/JS + Firebase + PWA | 白名單 `build:hosting`；`domain.js` 月底／多幣別計算；備份預覽合併＋留底 |
| **`[18]`** | `18_AromaCraft-Studio` | 手作精油配方與庫存 | 純 HTML/CSS/JS + Firebase/GAS + 單檔 | 前後端共用核心重算；三步驟精靈＋同列填量；快照不可變；離線佇列 |
| **`[19]`** | `19_DesktopFramesPlus` | 桌面實體收納面板 | C# `.NET 8` WPF + WinForms + Win32 | 65 項特徵化測試拆 18 `partial class`；三態搬移；九宮格切片；非同步啟動 |
| **`[21]`** | `21_LPR-Track-Analyzer` | 車牌時空軌跡與伴隨車 | 純靜態 Web + `vendor/` Leaflet/SheetJS | 24H 柱狀圖＋跨午夜；15s 透明去重；同廊道聚合＋貝茲分道；35m 補名 |
| **`[22]`** | `22_kid-stock-monopoly` | 親子白話新聞股市 PWA | Vite + TS + Vitest + PWA + SVG/CSS | 零 DOM＋PRNG＋千局模擬 Gate；8 狀態 FSM 原子寫入；iPad 單屏；雙層語音 |
| **`[23]`** | `23_Local-Keep-Notes` | 本機便箋＋Telegram 轉傳 | 純靜態 Web + 本機目錄／IndexedDB + PWA | 卡片便箋＋動態分割；5 秒復原＋垃圾桶；本機金鑰設定隔離不入雲端 |
| **`[DS]`** | `design-system` | 手機工具共用 Token 源 | W3C DTCG JSON + CSS + `validate-tokens.mjs` | 統一暖紙手帳視覺，`[data-series-app]` 換主色並驗 WCAG 與跨專案漂移 |
