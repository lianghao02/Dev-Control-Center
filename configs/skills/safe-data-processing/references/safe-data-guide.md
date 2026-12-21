# 原始資料安全處理完整指南 (Safe Data Processing Guide)

本文件整合原始資產唯讀保護、複製／搬移／刪除策略、同名衝突、多維重複判定、預覽／隔離復原、作業檢核清單與實作範例。

---

## 1. 來源唯讀與複製／搬移／刪除策略

- **來源目錄唯讀**：檔案預設以 `ReadOnly` 開啟，輸出統一寫入目標目錄或 `_processed/` / `_organized/`；僅當功能本身明確定義就地整理、作業前有清楚警示與二次確認、且目標已完成大小／雜湊驗證時，才可清理來源。
- **Copy > Move > Delete**：
  - **Copy（預設）**：磁碟空間不足時主動中斷提示，嚴禁未預告就降級成搬移。
  - **Move**：跨磁碟搬移採「先複製 ➜ 驗目標完整 ➜ 再清來源」或具三態中斷保護的搬移機制。
  - **Delete（標記 `DESTRUCTIVE`）**：嚴禁靜默刪除；作業前須已跑過 Dry Run 預覽並記錄日誌；GUI 以對話框列出刪除筆數與容量、CLI 須明確 `--yes` 或鍵入 `DELETE`；優先呼叫 Windows Shell API 移至「資源回收筒」並寫完整刪除路徑日誌。

---

## 2. 同名衝突與四級重複判定

### 五大同名衝突策略（嚴禁無提示覆寫）
1. **Version Suffix（建議預設）**：自動附加序號保留兩者，如 `IMG_0001 (1).jpg`、`report_v2.xlsx`。
2. **Skip**：保留目標、略過來源並記「衝突跳過」。
3. **Compare Hash**：大小與 SHA-256 皆同才安全跳過；內容不同則升級為 Version Suffix 或 Quarantine。
4. **Quarantine / Review**：移至 `_collisions/` 或 `_review/` 供人工核對。
5. **Prompt / Confirm**：GUI 顯示對話框選「覆寫、保留兩者、略過」。

### 四級重複判定階梯（嚴禁單憑檔名判重）
1. **Level 1 檔案大小**：不同直接排除。
2. **Level 2 頭尾快速雜湊**：大型影音先取前／後 4–8 KB 雜湊節省 I/O。
3. **Level 3 全檔 SHA-256**：相同才判定 `Exact Binary Duplicate`。
4. **Level 4 中繼資料／感知雜湊**：比對 EXIF 拍攝時間、機型或 pHash/dHash；**僅能標註「疑似重複」，絕不可自動刪除**。

---

## 3. 模擬預覽、隔離區與交易日誌

- **適度 Dry Run**：多檔改名、分類、搬移或不可逆作業提供 Dry Run 預覽清單（含 `Source`、`Destination`、`Action`、`Collision/Duplicate`、`Warning`）；單純無害輸出（如匯出一份新 Excel）不硬造複雜狀態機。
- **隔離區（Quarantine）**：遇損毀多媒體、含巨集 Office 檔、超長或非法檔名、無法判斷新舊的衝突檔，移至隔離目錄保留原檔名與原因清單（`quarantine_manifest.jsonl`），絕不直接丟棄。
- **交易日誌與還原**：大規模搬移／改名寫入 JSONL／CSV 紀錄（`timestamp`, `action`, `from`, `to`），中斷時可原路退回。

---

## 4. 作業前後檢核清單

- **作業前**：已掃描總檔數／總容量與格式分佈；目標磁碟預留 ≥ 20% 緩衝空間；已確認衝突策略與隔離目錄；高風險作業已完成 Dry Run 預覽。
- **作業後與來源完整性**：`成功 + 跳過 + 隔離 == 總輸入筆數`（零無聲遺失）；若為 Copy/Read-only 模式，來源檔案總數、大小與雜湊零變更；輸出抽樣或全量通過驗證並產出摘要報告。

---

## 5. 參考實作範例

### Python 複製優先＋衝突序號＋大小驗證
```python
import shutil
from pathlib import Path

def safe_copy_file(src: Path, dst_dir: Path, collision_policy: str = "suffix") -> Path:
    if not src.is_file():
        raise FileNotFoundError(f"來源檔案不存在: {src}")
    dst_dir.mkdir(parents=True, exist_ok=True)
    target = dst_dir / src.name
    if target.exists():
        if collision_policy == "skip":
            return target
        counter = 1
        while target.exists():
            target = dst_dir / f"{src.stem} ({counter}){src.suffix}"
            counter += 1
    shutil.copy2(src, target)
    if target.stat().st_size != src.stat().st_size:
        target.unlink(missing_ok=True)
        raise IOError(f"寫入驗證失敗：大小不一致 ({src} -> {target})")
    return target
```

### C# 同名衝突唯一路徑解析
```csharp
public static string ResolveUniquePath(string destinationPath) {
    if (!File.Exists(destinationPath)) return destinationPath;
    string dir = Path.GetDirectoryName(destinationPath)!;
    string name = Path.GetFileNameWithoutExtension(destinationPath);
    string ext = Path.GetExtension(destinationPath);
    int n = 1;
    string candidate;
    do { candidate = Path.Combine(dir, $"{name} ({n++}){ext}"); } while (File.Exists(candidate));
    return candidate;
}
```
