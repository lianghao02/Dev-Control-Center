# Windows 桌面架構、啟動效能與 UX 指南 (Windows UX Guide)

本文件整合 Windows 10／11 相容邊界、免安裝設計、冷啟動防假死、高 DPI 縮放、耗時任務互動、公務離線環境特徵、檢核項目與範例程式碼。

---

## 1. Windows 10／11 相容與公務離線環境

- **雙系統正式支援**：Windows 10（21H2+）與 Windows 11 不分主次；用 Win11 專屬 API／視覺前須偵測版本並提供 Win10 替代方案；Win11 編譯成功或 Linux 測試不等於 Win10 實機通過，須依 [Windows 雙系統清單](../checklists/windows-compatibility.md) 分別留證。
- **中文路徑與無管理員權限**：支援含中文與空白路徑，呼叫外部子處理程序一律安全引號包裹或用不受 Code Page 影響的 API；絕不寫入 `C:\Windows\` 或 `C:\Program Files\`，不要求 UAC 提權。
- **公務受限現場**：常見 4–8 GB RAM、HDD、實體隔離內網（無法呼叫外部 CDN／pip／npm）與嚴格防毒／EDR；預設本機離線優先、內建必要資源，不引入未授權的動態下載或強制聯網驗證。

---

## 2. 免安裝 Portable 隔離與啟動效能

- **免安裝定義**：解壓至任意路徑（含 USB／中文路徑／非原磁碟）雙擊即用，不要求預裝 Python、.NET SDK 或 Node.js（.NET 採 Self-contained；Python 採 `python_embed -s` 或 PyInstaller 封裝）。
- **程式與資料分離**：執行檔主體保持無狀態，使用者設定與產出存同級 `data/`、`config.json` 或 `%LOCALAPPDATA%\<AppName>\`；更新執行檔絕不覆寫或重設既有設定。
- **冷啟動零假死**：視窗優先呈現可互動，避免啟動前跑重型網路檢查、全磁碟掃描或阻塞 I/O；大型模型／字典採延遲初始化（Lazy Init），非必要檢查放背景工作緒完成後非同步更新角標。

---

## 3. 高 DPI 縮放與耗時任務互動

- **高 DPI 縮放（125%／150%／175%）**：WPF 採 `Grid`（`*`）與 `StackPanel`（不硬寫固定像素寬高）並開 `TextFormattingMode="Display"`；HTML／Tauri 採 `rem`、Flexbox、Grid 並允許折行或省略號，防放大後按鈕文字被裁切。
- **狀態透明**：隨時顯示目前狀態（閒置／處理中／完成／失敗）、目前步驟與錯誤補救方式。
- **長耗時任務四要素**：背景工作緒（`Task.Run`、`QThread`、Worker）搭配 ① 即時進度條（百分比或 Indeterminate）、② 進度文字（「第 42 / 150 筆」）、③ 可在迭代週期安全中止並清理暫存檔的「取消」鈕、④ 完成或中斷後的結果摘要對話框／通知（成功／失敗／跳過）。

---

## 4. 驗收檢核摘要

- **桌面 UX**：100%／125%／150% 縮放零截字破版；耗時任務視窗可拖曳、可取消、主鈕防連點；錯誤訊息指出原因與復原方法。
- **Portable 潔淨度**：不含原開發機絕對路徑與敏感設定；於無全域開發環境且含中文空白路徑可冷啟動並執行核心任務；更新後既有設定留存。

---

## 5. 防阻塞實作範例

### C# WPF 非同步背景初始化
```csharp
public MainWindow() {
    InitializeComponent();
    Loaded += async (_, _) => {
        StatusText.Text = "正在載入設定...";
        await Task.Run(() => LoadHeavyResources());
        StatusText.Text = "就緒";
    };
}
```

### Python PySide6 工作緒＋可取消進度回報
```python
class ConvertWorker(QThread):
    progress = Signal(int, str)
    finished = Signal()
    def run(self):
        for idx, img in enumerate(image_list):
            if self.isInterruptionRequested():
                break
            convert_image(img)
            self.progress.emit(idx + 1, img.name)
        self.finished.emit()
```
