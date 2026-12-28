# 輕量診斷黑盒子與日誌實戰規範 (Diagnostics & Logging)

目的：**讓工具在出錯時自己說清楚發生了什麼事，大幅減少靠截圖與文字猜錯的成本。**
導入原則：新專案預設內建；既有專案不需一次翻修，在修到難纏 Bug 或持續維護時順手補上即可。

---

## 1. 統一診斷摘要格式（一鍵複製貼回對話）

無論 Web 或桌面工具，給使用者複製或匯出的「診斷摘要」應為純文字或精簡 JSON，固定包含四項資訊：

1. **專案與版本**：App 名稱、版本號（或 Commit／建置時間）。
2. **執行環境**：
   - Web：User-Agent（或瀏覽器名稱）、Viewport 尺寸、`protocol`（`file:`／`https:`）與線上／離線狀態。
   - 桌面：OS 版本、Runtime 版本（Python／.NET）、DPI 縮放或啟動模式（可攜／安裝）。
3. **最近操作軌跡（Breadcrumbs）**：最近 10～20 筆關鍵動作（`時間 | 模組/動作 | 結果/筆數/耗時`），不含原始資料內容。
4. **最新錯誤細節**：錯誤類型、訊息與完整堆疊（含檔名與行號）。

---

## 2. 按專案型態的最小落地規格

### A. 純 Web / PWA / 離線單檔 HTML（零外部依賴）
- **全域攔截**：同時掛上 `window.addEventListener('error', ...)` 與 `window.addEventListener('unhandledrejection', ...)`；非同步操作與 `catch` 區塊須呼叫統一的 `diag.error(scope, err)`，嚴禁空吞。
- **記憶體環形緩衝（Ring Buffer）**：僅存最近 **50 筆**事件與錯誤在記憶體中，不撐爆記憶體、不依賴後端，完全相容 `file://` 雙擊離線開啟。
- **診斷出口（依介面方便擇一即可）**：
  - 設定／工具列內的「複製診斷紀錄」或「匯出診斷檔（.txt/.json）」按鈕；或
  - 低調入口：`Ctrl+Shift+D` 快捷鍵，或頁尾版本號連點 3 下跳出診斷視窗／直接複製。
- **可選診斷開關**：支援 `?debug=1`、`localStorage` 開關或介面內「診斷模式」勾選，開啟時同步將結構化軌跡印到 DevTools Console，平時保持 Console 乾淨。

### B. Python（PySide6 / Tkinter / CLI 工具）
- **輪替日誌檔**：使用標準庫 `logging.handlers.RotatingFileHandler`（`maxBytes=1_000_000`、`backupCount=3`、`encoding='utf-8'` 無 BOM）。
- **日誌存放路徑（絕不進 Git）**：
  - 優先程式同層 `logs/app.log`（須列入 `.gitignore`），方便免安裝可攜版隨身帶走檢視。
  - 若所在目錄唯讀或無寫入權限，自動退回 `%LOCALAPPDATA%\<AppName>\logs\app.log`。
- **全域未捕捉例外攔截**：
  - 必掛 `sys.excepthook` 與 `threading.excepthook`（Python 3.8+）。
  - PySide6／Qt 工具另掛 `qInstallMessageHandler` 捕捉 Qt 警告／錯誤與 Slot 異常。
- **使用者出口**：錯誤對話框與「設定／關於」選單附 **「複製錯誤摘要」** 與 **「開啟日誌資料夾」** 按鈕，並可提供 `--debug` 參數或診斷模式開關輸出細部 `DEBUG` 級別日誌。

### C. C# WPF / .NET 桌面工具
- **三大未捕捉例外攔截**：於 `App.xaml.cs` 同時掛上 `AppDomain.CurrentDomain.UnhandledException`、`Application.DispatcherUnhandledException` 與 `TaskScheduler.UnobservedTaskException`。
- **輪替日誌檔**：純文字 UTF-8（無 BOM），單檔上限 1～2 MB、保留最近 3 份；路徑同樣採「程式旁 `logs/`（進 `.gitignore`），不可寫則自動退回 `%LOCALAPPDATA%\<AppName>\logs\`」。
- **使用者出口**：崩潰提示窗或「關於／設定」提供 **「複製診斷資訊」** 與 **「開啟日誌資料夾」**，並保留診斷開關控制是否寫入詳細追蹤。

---

## 3. 脫敏紅線與除錯標記紀律

1. **公務與個資脫敏紅線**：
   - **可記**：時間戳、版本號、功能模組名、按鈕／動作代碼、資料筆數、型別、耗時（ms）、HTTP／Exit 狀態碼、錯誤堆疊。
   - **嚴禁記入日誌與診斷摘要**：真實姓名、身分證字號、電話、住址、銀行帳號、帳密、API Key／Token、公務案件檔案正文；檔案路徑或檔名若可能含案情個資，僅記副檔名、檔案大小或雜湊前 6 碼。
2. **嚴禁靜默吞錯**：`catch (e) {}`、`except Exception: pass` 僅允許在極少數已知可忽略的清理步驟（並附單行理由註解）；凡影響功能或資料流程者，一律寫入診斷紀錄並呈現明確狀態。
3. **區分臨時除錯與正式診斷**：
   - Agent 抓蟲期間加的臨時追蹤輸出，統一加前綴 `[DBG-TMP]`（例如 `console.log('[DBG-TMP] ...')`、`print('[DBG-TMP] ...')`）。
   - 交付前搜尋並全數清除 `[DBG-TMP]`，**不得誤刪**專案正式的錯誤攔截器與診斷出口。
