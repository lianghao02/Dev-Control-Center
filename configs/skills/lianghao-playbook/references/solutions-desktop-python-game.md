# Windows 桌面、Python 影音與遊戲引擎解法庫

本文件整理 Windows／WPF／COM、PDF 壓縮、防毒更新、Python／PyAV、大型封存與遊戲引擎的已驗證處方（括號為專案代號）。Web／公務解法見 [Web 與公務自動化解法庫](solutions-web-and-office.md)。

---

## 1. Windows 桌面、.NET/WPF、Office COM、PDF 與更新防禦

- **Office COM 孤兒處理程序、誤關使用者簡報與企業加密（IGEF） `[09]`**：
  - COM 呼叫限定專屬 STA 執行緒＋`SemaphoreSlim`；PowerPoint 唯讀開啟（`ReadOnly: -1`）並偵測既有處理程序與簡報數，僅自開實例且無他檔時才 `Quit()`；單分頁 Excel 採唯一檔名；於獨立 Core 方法逐層 `Marshal.FinalReleaseComObject` 後才 `GC.Collect()`＋`WaitForPendingFinalizers()`。
  - 面對公務機 GoPatrol／IGEF 加密鎖定轉出之 PDF，實作鎖檔偵測與引導解密後續跑流程。
- **零外部依賴三段式 PDF 壓縮黑底／反相／越壓越大與長條頁 OOM `[09]`**：
  - 輕度模式最佳化串流並重壓無遮罩大圖，**略過 `/SMask`、`/Mask`、`/ImageMask`、`/Decode` 與 `/DecodeParms`** 防透明黑底與掃描件反相；中高度改以 WinRT `Windows.Data.Pdf` 依視覺旋轉／裁切重繪 JPEG。
  - 全模式走暫存檔原子替換並加「壓後 ≥ 原檔則保留較小版」防呆；縮圖快取採「長邊上限」等比算圖、同份 PDF 批次開檔並與燈箱快取池分離防 OOM。
- **WPF 透明視窗縮放殘影、原生影片截圖失真與跨執行緒鎖檔 `[03][19]`**：
  - `AllowsTransparency` 視窗內容底板設 100% 不透明＋全面開 `ClipToBounds` 根除縮小殘影（`[19]`）。
  - 影片截圖改用 `MediaPlayer`＋`VideoDrawing`＋`DrawingVisual.DrawVideo` 按 `NaturalVideoWidth × NaturalVideoHeight` 原生擷取，搭配 `MediaOpened` 閘門防黑畫面；縮圖採 `BitmapCacheOption.OnLoad` 並 `.Freeze()` 後交背景執行緒，開 `FileShare.ReadWrite | FileShare.Delete`＋`CancellationTokenSource` 防清空鎖檔；JPG 轉檔保留 ICC/EXIF 且 AutoOrient 後歸正 `Orientation = 1`（`[03]`）。
  - 快捷鍵 `PreviewKeyDown` 處理長按連發節流並對緩衝期熱鍵設 `e.Handled = true`，防止事件漏給有焦點的相鄰按鈕（`[03]`）。
- **防毒短鎖「假升級」、中文／`%` 路徑與自毀驅動 `[07][09]`**：
  - 程式目錄（`current/` 或單檔 EXE）與使用者資料（`data/`、`Profiles/`）嚴格分離。
  - 更新批次檔必加 `chcp 65001 >nul`、`%` 轉 `%%`、精確 PID 等待結束、`move /Y` 5 次重試＋`errorlevel` 驗證＋失敗還原 `.bak`（替換未成絕不寫新 `version.txt`）；聯網更新加官方網域白名單、安裝前二次 SHA-256、解壓總位元組上限與精確檔案清冊比對；WebDriver 採「下載驗證完整再原子替換」防斷網自毀舊版。
- **實體檔案三態搬移、開機自啟與巨型 Win32 拆檔 `[19]`**：
  - 搬移檢查 `Exists(src)` 與 `Exists(dst)` 三態（完成／未移／雙存在），同框誤拖 No-op 防 `(1)` 副本，拆框退回桌面遇同名序號避讓。開機自啟寫 `Run` 機碼後讀回並核 `StartupApproved\Run`；捷徑改 `Task.Run` 非同步，UI 凍結降至 2–15ms。
  - 拆萬行 Win32 單體：打還原 Tag ➜ 特徵化與黃金檔測試 ➜ 拆 `partial class` 並複製相同 `using` 防 `dynamic` 漂移 ➜ 拆後故意改壞抽查測試網。
- **PowerShell 原生指令、Git 提速與長路徑打包 `[00][07]`**：
  - 封裝 `git.exe` 暫切 `$ErrorActionPreference = 'Continue'` 改驗 `$LASTEXITCODE`，且勿將原生指令管線接 `Select-Object -First 1`（PS 5.1 會提前中止管線使 `$LASTEXITCODE` 變 `-1`）；多 Repo 掃描改直呼 `git.exe status --porcelain=v2 --branch`（161s → 40s）。
  - 超深路徑備份採 Python 長路徑＋ZIP64，備份前偵測主程式執行即阻擋保 SQLite `-wal`；Python 可攜包改 `PySide6-Essentials`、嵌 `MSVCP140*.dll` 至 `runtime/` 並以 `Launcher.cs` 呼 `python_embed\python.exe -s`。

---

## 2. Python、PyAV 影音、AI 視覺與大型封存批次

- **零外部 `ffmpeg.exe` 依賴的純 PyAV 四路徑引擎與防漂移 `[01][12]`**：
  - 解碼（含 `.h265`/`.dav` 監控裸流）、封包級無損剪輯、精確重編碼與目標容量壓縮統一走 PyAV；捕捉 `InvalidDataError` 單片隔離不拖垮整批。
  - 保留精確有理數幀率（`fps_fraction`）依來源時間換算 PTS（29.97 fps 漂移 53ms → <5ms）；對異常容器 FPS（如 WMV `base_rate=1000`）設上下限並正規化非標準音訊 channel layout。
- **雙軌解耦、世代標記防 Seek 跳動與有界 Writer Queue `[01][12]`**：
  - 主播放、懸浮縮圖、AI 推論、影像存檔解耦不搶解碼鎖；Seek 引入 `_seek_generation` 世代號先停舊播放並丟棄舊世代訊號；UI 取消穿透長迴圈 `should_cancel` 回呼；批次寫檔走有界佇列，區分正常停止（排空寫完）與強制中斷。
  - `multiprocessing.Manager()` 子程序收尾時，狀態同步執行緒捕捉 `BrokenPipeError`/`EOFError`/`OSError` 平順退出。
- **AI 偵測碎片化與 Human-in-the-Loop 安全鏈 `[01][12]`**：
  - 維持偵測高召回不降靈敏度，透過後處理 `merge_adjacent_tracks` 合併碎片，並提供「單一目標鎖定追蹤」避免路人軌道；監視器以絕對位移判定抗抖動＋機車騎士融合框合併同波截圖。
  - 遮罩座標存未外擴原始值、渲染時套上限外擴並四邊裁切；人工關鍵影格優先不被自動覆寫；任何修改強制重設 `reviewed = False`；覆蓋檢查改全軌跡聯集提醒（預設取消、由人確認）。
- **多封存分卷階段式配對、日期信心仲裁與 Colab 抗 FUSE 斷線 `[14]`**：
  - 跨卷 Sidecar 比對採「全域階段式」：全檔案跑完高優先精確配對才進字首回退；僅靠上傳時間／`mtime` 者送 `Review/Low-Confidence-Date/`；自動修復 CP437/Big5 亂碼、攔截 1000:1 ZIP Bomb 與 Symlink、成對媒體衝突聯動遞增序號、寫入採 `.part` 同目錄原子改名。
  - Colab 處理 Google Drive 大型壓縮檔先分波複製至本機 SSD 解壓＋目錄存在即略過續跑＋16 執行緒 EXIF＋FUSE 自癒重試，避免 `Errno 107`。
- **PyInstaller Qt 打包與暫存隔離 `[03][12]`**：鎖定 DLL 路徑防誤載系統 PATH 他版 ICU DLL；必於「含中文空白路徑＋清空 Python 環境變數」實測啟停。`.lock`、診斷 log、UI 偏好全存 `%LOCALAPPDATA%\<AppName>\`。

---

## 3. 遊戲引擎、輸入法相容與雙軌音訊／語音

- **零 DOM 核心引擎＋千局統計模擬驗證 Gate `[16][22]`**：核心規則層禁觸 DOM 與 `Math.random()`，採可重現純值 PRNG（如 Mulberry32）＋獨立文案雜湊去重；經濟／掉落／策略改動必跑數百至千局無頭模擬驗證策略分化與零負數邊界；消耗 RNG 或結束回合先算完、原子寫入 `localStorage`（含檢核碼與無損遷移）再播動畫。
- **臺灣大千注音與系統 IME 隔離 `[16]`**：題目文字採 DOM 原生 `<ruby>` 與高辨識黑／宋體（禁書法體）；鍵盤判定放純事件層，以 `event.code` 映射並處理微軟注音 `composition` 事件，不塞進 Canvas。
- **實錄優先＋合成自動降級雙軌音訊／語音 `[16][22]`**：音樂音效優先載實錄 MP3／OGG，失敗降級 WebAudio 合成音；語音優先預錄 MP3，無檔降級 `zh-TW` TTS。
