---
name: windows-tool-ux
description: Windows 桌面與公務工具產品設計與 UX 體驗技能庫。專注於 Windows 10/11 雙相容、免安裝 Portable 架構、零假死快速啟動、高 DPI 縮放支援、耗時任務進度可取消性與公務無管理者權限環境相容。開發或審查 WPF、WinForms、Tauri、Electron、PowerShell GUI 等 Windows 桌面工具，處理啟動慢、畫面卡住、高 DPI 模糊或免安裝發行時使用。
---

# 🖥️ Windows Tool UX Skill

本技能提供 Windows 桌面應用程式（WPF、Python GUI、Tauri、PowerShell GUI、Portable Exe）在真實公務與雙系統環境下的產品架構、啟動效能與互動驗收規範。

## 核心體驗準則

1. **Windows 10／11 雙系統與公務現場相容**：正式支援 Windows 10（21H2+）與 Windows 11；支援中文使用者名稱與含空白路徑、無 Microsoft Store、無本機系統管理員（Admin）權限與無預裝 Office；所有設定與快取置於 `%LOCALAPPDATA%` 或同級 `data/`，不寫入 `C:\Program Files\`。
2. **免安裝 Portable 與資料隔離**：解壓縮到任意目錄即可執行，不要求預裝 Python／.NET SDK／Node.js；二進位主體與使用者資料嚴格分離，升級覆寫執行檔絕不覆蓋既有設定。
3. **零假死快速啟動**：主視窗立即呈現可互動，避免在 UI 執行緒跑阻塞 I/O、重量級磁碟掃描或無逾時網路請求；大型模型與字典採延遲初始化（Lazy Init）。
4. **耗時任務可取消與高 DPI 縮放**：耗時操作派發至背景工作緒並提供進度條、進度文字、可中止的取消鈕與結果摘要；排版採 `Grid`/`StackPanel` 或 `rem`/Flex/Grid，支援 100%／125%／150%／175% 縮放不截字。
5. **驗證與發布邊界**：開發用 `.venv` 通過不等於 Portable 發布通過，免安裝包須在無全域開發環境下驗證 Tcl/Tk、Qt、WebView2、DLL 與資源路徑；跨機與舊版淨空發布標準統一依 `lianghao-development` 之 [發布把關與變更日誌](../lianghao-development/references/release-and-changelog.md)，WPF／COM／防毒更新實例可對照 `lianghao-playbook`。

## 按需讀取檔案

- [Windows 桌面架構與 UX 指南](references/windows-ux-guide.md)：Win10／11 邊界、免安裝隔離、冷啟動與防阻塞範例、高 DPI 排版、長任務互動與公務離線硬體對策。
- [Windows 10／11 雙系統相容性清單](checklists/windows-compatibility.md)：雙系統實機驗收證據表與 WPF／Tauri／Python GUI 加測項目。
